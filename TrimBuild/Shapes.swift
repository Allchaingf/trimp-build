//
//  Shapes.swift
//  TrimBuild
//
//  Custom geometry: room outlines, animated trim line, corner & joint markers.
//  All iOS 14 compatible (Path / Shape / .trim).
//

import SwiftUI

// MARK: - Normalised room geometry (0...1 space)

enum RoomGeo {
    static func points(for shape: RoomShape) -> [CGPoint] {
        switch shape {
        case .rectangle:
            return [CGPoint(x: 0.12, y: 0.20), CGPoint(x: 0.88, y: 0.20),
                    CGPoint(x: 0.88, y: 0.80), CGPoint(x: 0.12, y: 0.80)]
        case .lShape:
            return [CGPoint(x: 0.12, y: 0.18), CGPoint(x: 0.62, y: 0.18),
                    CGPoint(x: 0.62, y: 0.50), CGPoint(x: 0.88, y: 0.50),
                    CGPoint(x: 0.88, y: 0.82), CGPoint(x: 0.12, y: 0.82)]
        case .custom:
            return [CGPoint(x: 0.14, y: 0.16), CGPoint(x: 0.70, y: 0.22),
                    CGPoint(x: 0.86, y: 0.58), CGPoint(x: 0.55, y: 0.84),
                    CGPoint(x: 0.16, y: 0.74)]
        }
    }

    static func scaled(_ pts: [CGPoint], in size: CGSize) -> [CGPoint] {
        pts.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
    }
}

// MARK: - Closed perimeter path

struct PerimeterShape: Shape {
    var normalizedPoints: [CGPoint]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let pts = RoomGeo.scaled(normalizedPoints, in: rect.size)
        guard let first = pts.first else { return p }
        p.move(to: first)
        for pt in pts.dropFirst() { p.addLine(to: pt) }
        p.closeSubpath()
        return p
    }
}

// MARK: - Diagonal (scarf) cut indicator

struct DiagonalCut: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return p
    }
}

// MARK: - Animated trim-run art (splash / onboarding)

struct PerimeterArt: View {
    var shape: RoomShape
    var progress: CGFloat          // 0...1 drawing progress
    var cornerPulse: CGFloat       // 0...1 corner marker glow
    var showJoints: Bool = true

    var body: some View {
        GeometryReader { geo in
            let pts = RoomGeo.points(for: shape)
            let scaled = RoomGeo.scaled(pts, in: geo.size)
            ZStack {
                // faint full outline
                PerimeterShape(normalizedPoints: pts)
                    .stroke(TB.trimLine.opacity(0.18), lineWidth: 3)

                // animated trim run
                PerimeterShape(normalizedPoints: pts)
                    .trim(from: 0, to: progress)
                    .stroke(TB.trimLine,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    .shadow(color: TB.trimLine.opacity(0.6), radius: 8)

                // corner miter markers
                ForEach(Array(scaled.enumerated()), id: \.offset) { idx, pt in
                    CornerMarker(exterior: idx % 3 == 2)
                        .scaleEffect(0.7 + cornerPulse * 0.5)
                        .opacity(Double(0.5 + cornerPulse * 0.5))
                        .position(pt)
                }

                // joint dots along edges
                if showJoints {
                    ForEach(Array(jointDots(scaled).enumerated()), id: \.offset) { _, pt in
                        Circle().fill(TB.jointMark)
                            .frame(width: 9, height: 9)
                            .shadow(color: TB.yellowGlow, radius: 5)
                            .position(pt)
                    }
                }
            }
        }
    }

    private func jointDots(_ pts: [CGPoint]) -> [CGPoint] {
        guard pts.count > 1 else { return [] }
        var dots: [CGPoint] = []
        for i in pts.indices {
            let a = pts[i]
            let b = pts[(i + 1) % pts.count]
            dots.append(CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2))
        }
        return Array(dots.prefix(3))
    }
}

// MARK: - Corner marker glyph

struct CornerMarker: View {
    var exterior: Bool = false
    var size: CGFloat = 26
    var body: some View {
        ZStack {
            Circle().fill(TB.cornerMark)
                .frame(width: size, height: size)
                .shadow(color: TB.orangeGlow, radius: 6)
            Image(systemName: exterior ? "arrow.up.left.and.arrow.down.right"
                                       : "arrow.down.right.and.arrow.up.left")
                .font(.system(size: size * 0.42, weight: .black))
                .foregroundColor(TB.onPrimary)
        }
    }
}

// MARK: - Static corner-map canvas (tap to select)

struct CornerMapCanvas: View {
    var room: Room
    var selectedCornerID: UUID?
    var onTapCorner: (Corner) -> Void

    var body: some View {
        GeometryReader { geo in
            let pts = RoomGeo.points(for: room.shape)
            let scaled = RoomGeo.scaled(pts, in: geo.size)
            ZStack {
                PerimeterShape(normalizedPoints: pts)
                    .stroke(TB.trimLine, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .shadow(color: TB.trimLine.opacity(0.5), radius: 6)

                // joint dots
                ForEach(Array(midPoints(scaled).enumerated()), id: \.offset) { _, pt in
                    Circle().fill(TB.jointMark).frame(width: 8, height: 8).position(pt)
                }

                // numbered corner markers, aligned to actual corners
                ForEach(Array(room.corners.prefix(scaled.count).enumerated()), id: \.element.id) { idx, corner in
                    CornerNode(corner: corner, selected: corner.id == selectedCornerID) {
                        onTapCorner(corner)
                    }
                    .position(scaled[idx])
                }
            }
        }
    }

    private func midPoints(_ pts: [CGPoint]) -> [CGPoint] {
        guard pts.count > 1 else { return [] }
        return pts.indices.map { i in
            let a = pts[i]; let b = pts[(i + 1) % pts.count]
            return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
    }
}

private struct CornerNode: View {
    var corner: Corner
    var selected: Bool
    var onTap: () -> Void
    var body: some View {
        let dim: CGFloat = selected ? 36 : 30
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(corner.type.color)
                    .frame(width: dim, height: dim)
                    .shadow(color: corner.type.color.opacity(0.6), radius: 6)
                Text("\(corner.number)")
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(TB.onPrimary)
            }
            .overlay(
                Circle().stroke(Color.white.opacity(selected ? 0.9 : 0), lineWidth: 2)
            )
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Layout board canvas (read-only plan)

struct LayoutCanvas: View {
    var room: Room
    var body: some View {
        GeometryReader { geo in
            let pts = RoomGeo.points(for: room.shape)
            let scaled = RoomGeo.scaled(pts, in: geo.size)
            ZStack {
                PerimeterShape(normalizedPoints: pts)
                    .fill(TB.trimLine.opacity(0.06))
                PerimeterShape(normalizedPoints: pts)
                    .stroke(TB.trimLine, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))

                // wall length labels at midpoints
                ForEach(Array(midSegments(scaled).enumerated()), id: \.offset) { idx, seg in
                    if idx < room.walls.count {
                        Text("\(fmt(room.walls[idx].length))\(room.unitSymbol)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(TB.titleText)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(TB.bgDeep.opacity(0.8))
                            .cornerRadius(5)
                            .position(seg)
                    }
                }

                // corners
                ForEach(Array(room.corners.prefix(scaled.count).enumerated()), id: \.element.id) { idx, corner in
                    CornerMarker(exterior: corner.type == .exterior, size: 22)
                        .position(scaled[idx])
                }

                // joints (yellow)
                ForEach(Array(midSegments(scaled).prefix(room.joints.count).enumerated()), id: \.offset) { _, pt in
                    Circle().fill(TB.jointMark).frame(width: 10, height: 10)
                        .shadow(color: TB.yellowGlow, radius: 4).position(pt)
                }
            }
        }
    }

    private func midSegments(_ pts: [CGPoint]) -> [CGPoint] {
        guard pts.count > 1 else { return [] }
        return pts.indices.map { i in
            let a = pts[i]; let b = pts[(i + 1) % pts.count]
            return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
    }
    private func fmt(_ d: Double) -> String {
        d == d.rounded() ? String(Int(d)) : String(format: "%.1f", d)
    }
}

// MARK: - Stick layout bars (cut list visualisation)

struct StickBars: View {
    var layout: StickLayout
    var unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(layout.sticks.enumerated()), id: \.offset) { idx, pieces in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Stick \(idx + 1)").font(.system(size: 11, weight: .bold))
                            .foregroundColor(TB.onCardSub)
                        Spacer()
                        Text("offcut \(fmt(layout.offcuts[idx]))\(unit)")
                            .font(.system(size: 10, weight: .semibold)).foregroundColor(TB.onCardMuted)
                    }
                    GeometryReader { geo in
                        HStack(spacing: 2) {
                            ForEach(Array(pieces.enumerated()), id: \.offset) { _, len in
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(TB.primaryGradient)
                                    .frame(width: max(8, geo.size.width * CGFloat(len / layout.stickLength) - 2))
                                    .overlay(Text(fmt(len)).font(.system(size: 8, weight: .bold))
                                        .foregroundColor(TB.onPrimary))
                            }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(TB.jointMark.opacity(0.35))
                                .frame(width: max(0, geo.size.width * CGFloat(layout.offcuts[idx] / layout.stickLength)))
                        }
                    }
                    .frame(height: 22)
                }
            }
        }
    }
    private func fmt(_ d: Double) -> String { String(format: "%.2f", d) }
}
