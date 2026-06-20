//
//  SignaturePad.swift
//  TrimBuild
//
//  Finger-drawn signature capture, exported to PNG Data.
//

import SwiftUI

struct SignaturePad: View {
    @Binding var signatureData: Data?
    @State private var lines: [[CGPoint]] = []
    @State private var current: [CGPoint] = []
    @State private var canvasSize: CGSize = .zero

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(Color.white)
                RoundedRectangle(cornerRadius: 14).stroke(TB.cardBorder, lineWidth: 1)

                // baseline
                GeometryReader { geo in
                    Path { p in
                        p.move(to: CGPoint(x: 20, y: geo.size.height * 0.75))
                        p.addLine(to: CGPoint(x: geo.size.width - 20, y: geo.size.height * 0.75))
                    }.stroke(TB.onCardMuted.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }

                // ink
                SignatureLines(lines: lines, current: current)
                    .stroke(Color(hex: 0x102A4A), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                if lines.isEmpty && current.isEmpty {
                    Text("Sign here").font(.system(size: 14, weight: .semibold))
                        .foregroundColor(TB.onCardMuted)
                }
            }
            .frame(height: 170)
            .background(GeometryReader { g in Color.clear.onAppear { canvasSize = g.size } })
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in current.append(v.location) }
                    .onEnded { _ in
                        if !current.isEmpty { lines.append(current); current = [] }
                        export()
                    }
            )

            HStack(spacing: 10) {
                TBButton(title: "Clear", icon: "trash", kind: .ghost) {
                    lines = []; current = []; signatureData = nil
                }
                if signatureData != nil {
                    StatusBadge(text: "Captured", color: TB.ok, icon: "checkmark.circle.fill")
                }
            }
        }
        .onAppear {
            // Show an existing signature thumbnail state (cannot reconstruct strokes,
            // but mark as captured if data exists).
        }
    }

    private func export() {
        guard canvasSize.width > 0 else { return }
        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))
            UIColor(hex: 0x102A4A).setStroke()
            let path = UIBezierPath()
            path.lineWidth = 2.5
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            for stroke in lines {
                guard let first = stroke.first else { continue }
                path.move(to: first)
                for pt in stroke.dropFirst() { path.addLine(to: pt) }
            }
            path.stroke()
        }
        signatureData = image.pngData()
    }
}

private struct SignatureLines: Shape {
    var lines: [[CGPoint]]
    var current: [CGPoint]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        func draw(_ pts: [CGPoint]) {
            guard let first = pts.first else { return }
            p.move(to: first)
            for pt in pts.dropFirst() { p.addLine(to: pt) }
        }
        lines.forEach { draw($0) }
        draw(current)
        return p
    }
}
