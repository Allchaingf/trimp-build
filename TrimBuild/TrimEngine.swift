//
//  TrimEngine.swift
//  TrimBuild
//
//  The core: linear metre maths, corner detection, and stick bin-packing.
//  Pure functions — no side effects — so they are easy to reason about and test.
//

import Foundation

struct StickLayout {
    var stickLength: Double
    var sticks: [[Double]]      // each stick = list of piece lengths placed on it
    var offcuts: [Double]       // leftover at the end of each used stick
    var scarfJoints: Int        // splits forced on walls longer than a stick
    var cornerJoints: Int

    var stickCount: Int { sticks.count }
    var totalStickLength: Double { Double(stickCount) * stickLength }
    var usedLength: Double { sticks.flatMap { $0 }.reduce(0, +) }
    var totalOffcut: Double { max(0, totalStickLength - usedLength) }
    var wastePercent: Double {
        guard totalStickLength > 0 else { return 0 }
        return (totalOffcut / totalStickLength) * 100
    }
    var totalJoints: Int { scarfJoints + cornerJoints }
}

enum TrimEngine {

    // MARK: Linear metres

    static func perimeter(_ walls: [Wall]) -> Double {
        walls.reduce(0) { $0 + max(0, $1.length) }
    }

    static func openingsTotal(_ openings: [Opening]) -> Double {
        openings.reduce(0) { $0 + max(0, $1.width) }
    }

    /// Perimeter minus openings (never below zero).
    static func netLength(walls: [Wall], openings: [Opening]) -> Double {
        max(0, perimeter(walls) - openingsTotal(openings))
    }

    /// Net length plus a waste allowance for miter cuts.
    static func totalWithWaste(net: Double, wastePercent: Double) -> Double {
        net * (1 + max(0, wastePercent) / 100)
    }

    // MARK: Corners

    /// Generates a sensible default corner map for a shape / wall count.
    /// Rectangles → 4 interior corners. L-shapes → 5 interior + 1 exterior.
    static func defaultCorners(shape: RoomShape, wallCount: Int) -> [Corner] {
        let count: Int
        switch shape {
        case .rectangle: count = 4
        case .lShape:    count = 6
        case .custom:    count = max(3, wallCount)
        }
        return (0..<count).map { i in
            var c = Corner(number: i + 1)
            // L-shape has one outward (exterior) corner, typically corner 4.
            if shape == .lShape && i == 3 { c.type = .exterior }
            c.direction = (i % 2 == 0) ? .left : .right
            c.miterAngle = 45
            return c
        }
    }

    // MARK: Stick layout (bin packing)

    /// Builds a cut list by packing required wall runs onto sticks of a fixed length.
    /// Long walls are split (scarf joints); remainders are packed first-fit-decreasing
    /// to minimise the number of sticks and visible joints.
    static func packSticks(pieces rawPieces: [Double],
                           stickLength: Double,
                           cornerJoints: Int) -> StickLayout {
        let stick = max(0.1, stickLength)
        var sticks: [[Double]] = []
        var scarf = 0

        // 1. Break long walls into full-stick segments + a remainder.
        var remainders: [Double] = []
        for raw in rawPieces where raw > 0.001 {
            var len = raw
            while len > stick + 0.0001 {
                sticks.append([stick])      // a full dedicated stick
                len -= stick
                scarf += 1                  // each split is a scarf joint
            }
            if len > 0.0001 { remainders.append(len) }
        }

        // 2. First-fit-decreasing pack the remainders.
        let sorted = remainders.sorted(by: >)
        // capacity left on each remainder-bin
        var bins: [Double] = []             // remaining capacity per bin
        var binPieces: [[Double]] = []
        for piece in sorted {
            var placed = false
            for i in bins.indices {
                if bins[i] + 0.0001 >= piece {
                    bins[i] -= piece
                    binPieces[i].append(piece)
                    placed = true
                    break
                }
            }
            if !placed {
                bins.append(stick - piece)
                binPieces.append([piece])
            }
        }
        sticks.append(contentsOf: binPieces)

        let offcuts = sticks.map { placed -> Double in
            max(0, stick - placed.reduce(0, +))
        }

        return StickLayout(stickLength: stick,
                           sticks: sticks,
                           offcuts: offcuts,
                           scarfJoints: scarf,
                           cornerJoints: cornerJoints)
    }

    /// Builds the per-wall required run, subtracting openings proportionally.
    static func wallRuns(walls: [Wall], openings: [Opening]) -> [Double] {
        let totalOpen = openingsTotal(openings)
        let perim = perimeter(walls)
        guard perim > 0 else { return walls.map { max(0, $0.length) } }
        // Distribute opening subtraction proportionally across walls.
        return walls.map { wall in
            let share = totalOpen * (max(0, wall.length) / perim)
            return max(0, wall.length - share)
        }
    }

    // MARK: Materials & cost

    struct MaterialResult {
        var sticks: Int
        var casingMetres: Double
        var capsAndJoiners: Int
        var fixings: Int
    }

    static func materials(for room: Room, layout: StickLayout) -> MaterialResult {
        let casing = room.casings.reduce(0) { $0 + max(0, $1.length) }
        let caps = room.ends.reduce(0) { $0 + ($1.endCap ? $1.count : 0) }
        let joiners = layout.totalJoints
        let net = netLength(walls: room.walls, openings: room.openings)
        let fixings = Int(ceil(max(0, net) / 0.4))   // ~1 fixing every 0.4 units
        return MaterialResult(sticks: layout.stickCount,
                              casingMetres: casing,
                              capsAndJoiners: caps + joiners,
                              fixings: fixings)
    }

    struct CostResult {
        var trim: Double
        var casing: Double
        var consumables: Double
        var subtotal: Double
        var reserve: Double
        var total: Double
    }

    static func cost(for room: Room, materials: MaterialResult) -> CostResult {
        let trim = Double(materials.sticks) * max(0, room.cost.trimRatePerStick)
        let casing = materials.casingMetres * max(0, room.cost.casingRatePerMetre)
        let consumables = max(0, room.cost.consumables)
        let subtotal = trim + casing + consumables
        let reserve = subtotal * 0.10        // 10% contingency
        return CostResult(trim: trim, casing: casing, consumables: consumables,
                          subtotal: subtotal, reserve: reserve, total: subtotal + reserve)
    }

    /// One-shot computation used by several screens.
    static func computeLayout(for room: Room) -> StickLayout {
        let runs = wallRuns(walls: room.walls, openings: room.openings)
        // Apply waste by inflating each run slightly so packing reflects the allowance.
        let factor = 1 + max(0, room.cutWastePercent) / 100
        let padded = runs.map { $0 * factor }
        return packSticks(pieces: padded,
                          stickLength: room.stickLength,
                          cornerJoints: room.corners.count)
    }
}
