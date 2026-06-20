//
//  PDFExporter.swift
//  TrimBuild
//
//  Builds a local PDF trim report and a share sheet to export it.
//

import SwiftUI
import UIKit

struct ReportSections: OptionSet {
    let rawValue: Int
    static let perimeter = ReportSections(rawValue: 1 << 0)
    static let corners   = ReportSections(rawValue: 1 << 1)
    static let cutList   = ReportSections(rawValue: 1 << 2)
    static let materials = ReportSections(rawValue: 1 << 3)
    static let cost      = ReportSections(rawValue: 1 << 4)
    static let signoff   = ReportSections(rawValue: 1 << 5)
    static let defects   = ReportSections(rawValue: 1 << 6)
    static let all: ReportSections = [.perimeter, .corners, .cutList, .materials, .cost, .signoff, .defects]
}

enum PDFExporter {

    static func makeReport(project: String, rooms: [Room],
                           sections: ReportSections, notes: String) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("TrimBuild-\(sanitize(project)).pdf")

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = 0
                func newPage() { ctx.beginPage(); y = 48 }
                newPage()

                y = drawHeader(project: project, at: y, width: pageW)

                for room in rooms {
                    if y > pageH - 140 { newPage() }
                    y = drawRoom(room, sections: sections, at: y, width: pageW, ctx: ctx, pageH: pageH, newPage: { newPage() })
                }

                if !notes.isEmpty {
                    if y > pageH - 120 { newPage() }
                    y = drawSubTitle("Notes", at: y)
                    y = drawBody(notes, at: y, width: pageW)
                }

                y = drawBody("Generated locally by Trim Build · no account · data stays on device.",
                             at: pageH - 50, width: pageW, color: UIColor(hex: 0x8AA0BE))
            }
            return url
        } catch {
            print("PDF error: \(error)")
            return nil
        }
    }

    // MARK: drawing helpers

    private static func drawHeader(project: String, at y: CGFloat, width: CGFloat) -> CGFloat {
        let title = "TRIM BUILD — TRIM PLAN REPORT"
        title.draw(at: CGPoint(x: 48, y: y), withAttributes: [
            .font: UIFont.systemFont(ofSize: 18, weight: .heavy),
            .foregroundColor: UIColor(hex: 0xF77B1C)
        ])
        let sub = "Project: \(project)    ·    \(dateString())"
        sub.draw(at: CGPoint(x: 48, y: y + 26), withAttributes: [
            .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: UIColor(hex: 0x44587A)
        ])
        let rule = UIBezierPath()
        rule.move(to: CGPoint(x: 48, y: y + 48))
        rule.addLine(to: CGPoint(x: width - 48, y: y + 48))
        UIColor(hex: 0x4DA3F0).setStroke()
        rule.lineWidth = 1.5
        rule.stroke()
        return y + 66
    }

    private static func drawRoom(_ room: Room, sections: ReportSections, at startY: CGFloat,
                                 width: CGFloat, ctx: UIGraphicsPDFRendererContext, pageH: CGFloat,
                                 newPage: () -> Void) -> CGFloat {
        var y = startY
        y = drawTitle("Room: \(room.title)", at: y)
        y = drawBody("Trim: \(room.trimType.short) · Shape: \(room.shape.label) · Status: \(room.status.label) · Units: \(room.unitSymbol)", at: y, width: width)

        let layout = TrimEngine.computeLayout(for: room)
        let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
        let total = TrimEngine.totalWithWaste(net: net, wastePercent: room.cutWastePercent)

        if sections.contains(.perimeter) {
            y = drawSubTitle("Perimeter & Length", at: y)
            y = drawBody("Perimeter: \(f(TrimEngine.perimeter(room.walls)))\(room.unitSymbol)  ·  Openings: -\(f(TrimEngine.openingsTotal(room.openings)))\(room.unitSymbol)  ·  Net: \(f(net))\(room.unitSymbol)  ·  With waste: \(f(total))\(room.unitSymbol)", at: y, width: width)
        }
        if sections.contains(.corners) {
            let interior = room.corners.filter { $0.type == .interior }.count
            let exterior = room.corners.count - interior
            y = drawSubTitle("Corners", at: y)
            y = drawBody("Total: \(room.corners.count)  ·  Interior: \(interior)  ·  Exterior: \(exterior)  ·  Miters: 45° standard", at: y, width: width)
        }
        if sections.contains(.cutList) {
            y = drawSubTitle("Cut List & Sticks", at: y)
            y = drawBody("Stick length: \(f(room.stickLength))\(room.unitSymbol)  ·  Sticks: \(layout.stickCount)  ·  Joints: \(layout.totalJoints)  ·  Waste: \(f(layout.wastePercent))%", at: y, width: width)
        }
        if sections.contains(.materials) {
            let mats = TrimEngine.materials(for: room, layout: layout)
            y = drawSubTitle("Materials", at: y)
            y = drawBody("Sticks: \(mats.sticks)  ·  Casing: \(f(mats.casingMetres))\(room.unitSymbol)  ·  Caps/Joiners: \(mats.capsAndJoiners)  ·  Fixings: \(mats.fixings)", at: y, width: width)
        }
        if sections.contains(.cost) {
            let mats = TrimEngine.materials(for: room, layout: layout)
            let cost = TrimEngine.cost(for: room, materials: mats)
            y = drawSubTitle("Cost Estimate (\(room.cost.currency))", at: y)
            y = drawBody("Trim: \(money(cost.trim))  ·  Casing: \(money(cost.casing))  ·  Consumables: \(money(cost.consumables))  ·  Reserve: \(money(cost.reserve))  ·  TOTAL: \(money(cost.total))", at: y, width: width)
        }
        if sections.contains(.defects) && !room.defects.isEmpty {
            y = drawSubTitle("Defects", at: y)
            for d in room.defects {
                y = drawBody("• \(d.kind.label) (sev \(d.severity)/5) — \(d.fixAction.isEmpty ? "no action noted" : d.fixAction)", at: y, width: width)
            }
        }
        if sections.contains(.signoff) && room.signoff.signed {
            y = drawSubTitle("Approval", at: y)
            y = drawBody("Decision: \(room.signoff.decision.label)  ·  Reviewer: \(room.signoff.reviewer)  ·  \(dateString(room.signoff.date))", at: y, width: width)
        }

        y += 10
        let rule = UIBezierPath()
        rule.move(to: CGPoint(x: 48, y: y)); rule.addLine(to: CGPoint(x: width - 48, y: y))
        UIColor(hex: 0xC6D8ED).setStroke(); rule.lineWidth = 0.6; rule.stroke()
        return y + 16
    }

    private static func drawTitle(_ s: String, at y: CGFloat) -> CGFloat {
        s.draw(at: CGPoint(x: 48, y: y), withAttributes: [
            .font: UIFont.systemFont(ofSize: 15, weight: .heavy),
            .foregroundColor: UIColor(hex: 0x102A4A)])
        return y + 22
    }
    private static func drawSubTitle(_ s: String, at y: CGFloat) -> CGFloat {
        s.draw(at: CGPoint(x: 48, y: y), withAttributes: [
            .font: UIFont.systemFont(ofSize: 12, weight: .bold),
            .foregroundColor: UIColor(hex: 0xF77B1C)])
        return y + 18
    }
    private static func drawBody(_ s: String, at y: CGFloat, width: CGFloat,
                                 color: UIColor = UIColor(hex: 0x44587A)) -> CGFloat {
        let rect = CGRect(x: 48, y: y, width: width - 96, height: 200)
        let style = NSMutableParagraphStyle(); style.lineBreakMode = .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10.5, weight: .regular),
            .foregroundColor: color, .paragraphStyle: style]
        let bounding = (s as NSString).boundingRect(with: CGSize(width: width - 96, height: 400),
                                                    options: [.usesLineFragmentOrigin],
                                                    attributes: attrs, context: nil)
        (s as NSString).draw(in: rect, withAttributes: attrs)
        return y + max(16, bounding.height + 6)
    }

    // MARK: format
    private static func f(_ d: Double) -> String { d == d.rounded() ? String(Int(d)) : String(format: "%.2f", d) }
    private static func money(_ d: Double) -> String { String(format: "%.2f", d) }
    private static func sanitize(_ s: String) -> String {
        s.components(separatedBy: CharacterSet.alphanumerics.inverted).joined(separator: "-")
    }
    private static func dateString(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
        return f.string(from: date)
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
