//
//  Models.swift
//  TrimBuild
//
//  All data structures. Everything is Codable for local JSON persistence.
//

import Foundation
import SwiftUI

// MARK: - Enums

enum TrimType: String, Codable, CaseIterable, Identifiable {
    case skirting, cornice, doorCasing
    var id: String { rawValue }
    var title: String {
        switch self {
        case .skirting:   return "Skirting (floor)"
        case .cornice:    return "Cornice (ceiling)"
        case .doorCasing: return "Door Casing"
        }
    }
    var short: String {
        switch self {
        case .skirting:   return "Skirting"
        case .cornice:    return "Cornice"
        case .doorCasing: return "Casing"
        }
    }
    var icon: String {
        switch self {
        case .skirting:   return "ruler.fill"
        case .cornice:    return "rectangle.grid.1x2.fill"
        case .doorCasing: return "rectangle.portrait"
        }
    }
}

enum Units: String, Codable, CaseIterable, Identifiable {
    case meters, feet
    var id: String { rawValue }
    var label: String { self == .meters ? "Meters (m)" : "Feet (ft)" }
    var symbol: String { self == .meters ? "m" : "ft" }
}

enum RoomShape: String, Codable, CaseIterable, Identifiable {
    case rectangle, lShape, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .rectangle: return "Rectangle"
        case .lShape:    return "L-Shape"
        case .custom:    return "Custom"
        }
    }
    var defaultWallCount: Int {
        switch self {
        case .rectangle: return 4
        case .lShape:    return 6
        case .custom:    return 4
        }
    }
}

enum RoomStatus: String, Codable, CaseIterable, Identifiable {
    case planned, inProgress, done, defect
    var id: String { rawValue }
    var label: String {
        switch self {
        case .planned:    return "Planned"
        case .inProgress: return "In Progress"
        case .done:       return "Done"
        case .defect:     return "Defect"
        }
    }
    var color: Color {
        switch self {
        case .planned:    return TB.subtitleText
        case .inProgress: return TB.working
        case .done:       return TB.ok
        case .defect:     return TB.danger
        }
    }
    var icon: String {
        switch self {
        case .planned:    return "circle"
        case .inProgress: return "hammer.fill"
        case .done:       return "checkmark.seal.fill"
        case .defect:     return "exclamationmark.triangle.fill"
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low, medium, high
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .low:    return TB.ok
        case .medium: return TB.attention
        case .high:   return TB.danger
        }
    }
}

enum CornerType: String, Codable, CaseIterable, Identifiable {
    case interior, exterior
    var id: String { rawValue }
    var label: String { self == .interior ? "Interior" : "Exterior" }
    var icon: String { self == .interior ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right" }
    var color: Color { self == .interior ? TB.primary : TB.secondary }
}

enum MiterDirection: String, Codable, CaseIterable, Identifiable {
    case left, right
    var id: String { rawValue }
    var label: String { self == .left ? "Left miter" : "Right miter" }
}

enum OpeningKind: String, Codable, CaseIterable, Identifiable {
    case door, window, arch, passage
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .door:    return "rectangle.portrait"
        case .window:  return "square.split.2x1"
        case .arch:    return "triangle"
        case .passage: return "arrow.left.and.right"
        }
    }
}

enum TrimMaterial: String, Codable, CaseIterable, Identifiable {
    case mdf, wood, pvc, plaster
    var id: String { rawValue }
    var label: String {
        switch self {
        case .mdf:     return "MDF"
        case .wood:    return "Wood"
        case .pvc:     return "PVC"
        case .plaster: return "Plaster"
        }
    }
}

enum JointType: String, Codable, CaseIterable, Identifiable {
    case scarf, butt, corner
    var id: String { rawValue }
    var label: String {
        switch self {
        case .scarf:  return "Scarf (angled)"
        case .butt:   return "Butt"
        case .corner: return "Corner"
        }
    }
}

enum EndKind: String, Codable, CaseIterable, Identifiable {
    case returnToWall, endCap, scribe
    var id: String { rawValue }
    var label: String {
        switch self {
        case .returnToWall: return "Return to wall"
        case .endCap:       return "End cap"
        case .scribe:       return "Scribe"
        }
    }
}

enum DefectKind: String, Codable, CaseIterable, Identifiable {
    case gap, badMiter, lifting, scratch, splitJoint
    var id: String { rawValue }
    var label: String {
        switch self {
        case .gap:        return "Corner gap"
        case .badMiter:   return "Bad miter"
        case .lifting:    return "Lifting trim"
        case .scratch:    return "Scratch / dent"
        case .splitJoint: return "Split joint"
        }
    }
}

enum SignoffDecision: String, Codable, CaseIterable, Identifiable {
    case approved, rework, rejected
    var id: String { rawValue }
    var label: String {
        switch self {
        case .approved: return "Approved"
        case .rework:   return "Needs Rework"
        case .rejected: return "Rejected"
        }
    }
    var color: Color {
        switch self {
        case .approved: return TB.ok
        case .rework:   return TB.attention
        case .rejected: return TB.danger
        }
    }
}

enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case buyTrim, checkCorners, glueSet, inspect, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .buyTrim:      return "Buy more trim"
        case .checkCorners: return "Check angles before cut"
        case .glueSet:      return "Let glue set"
        case .inspect:      return "Inspect / fit check"
        case .custom:       return "Custom"
        }
    }
    var icon: String {
        switch self {
        case .buyTrim:      return "cart.fill"
        case .checkCorners: return "ruler.fill"
        case .glueSet:      return "clock.fill"
        case .inspect:      return "checkmark.circle.fill"
        case .custom:       return "bell.fill"
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none, daily, weekly
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

// MARK: - Sub-models

struct Wall: Identifiable, Codable, Hashable {
    var id = UUID()
    var label: String
    var length: Double          // in current room units
}

struct Opening: Identifiable, Codable, Hashable {
    var id = UUID()
    var label: String
    var width: Double
    var kind: OpeningKind = .door
}

struct Corner: Identifiable, Codable, Hashable {
    var id = UUID()
    var number: Int
    var type: CornerType = .interior
    var miterAngle: Double = 45
    var direction: MiterDirection = .left
}

struct ProfileSpec: Codable, Hashable {
    var name: String = "Standard 90mm"
    var heightMM: Double = 90
    var material: TrimMaterial = .mdf
    var coverageNote: String = "Wall base, single side"
    var applied: Bool = false
}

struct JointPlan: Identifiable, Codable, Hashable {
    var id = UUID()
    var wallLabel: String
    var type: JointType = .scarf
    var scarfAngle: Double = 30
    var positionNote: String = "Mid-wall, away from sightline"
}

struct EndItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: EndKind = .returnToWall
    var returnCut: Double = 45
    var endCap: Bool = false
    var count: Int = 1
}

struct Casing: Identifiable, Codable, Hashable {
    var id = UUID()
    var openingLabel: String
    var length: Double          // total casing run for the opening
    var topMiters: Int = 2
    var plinthBlock: Bool = false
}

struct DefectNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: DefectKind = .gap
    var severity: Int = 3       // 1...5
    var fixAction: String = ""
    var caption: String = ""
    var photo: Data? = nil
    var date: Date = Date()
}

struct PhotoMarkup: Identifiable, Codable, Hashable {
    var id = UUID()
    var caption: String = ""
    var area: String = "Wall base"
    var severity: Int = 2
    var photo: Data? = nil
    var date: Date = Date()
}

struct CostInputs: Codable, Hashable {
    var trimRatePerStick: Double = 14
    var casingRatePerMetre: Double = 6
    var consumables: Double = 25
    var currency: String = "USD"
}

struct InstallPlan: Codable, Hashable {
    var startWall: String = ""
    var direction: String = "Clockwise"
    var finishPoint: String = "Behind door swing"
    var notes: String = ""
}

struct LayoutPrefs: Codable, Hashable {
    var canvasSize: String = "A4"
    var snap: Bool = true
    var notes: String = ""
    var placed: Bool = false
}

struct Signoff: Codable, Hashable {
    var reviewer: String = ""
    var decision: SignoffDecision = .approved
    var comment: String = ""
    var signature: Data? = nil
    var date: Date = Date()
    var signed: Bool = false
}

// MARK: - Room (the aggregate)

struct Room: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var projectName: String = "My Project"
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var status: RoomStatus = .planned
    var priority: Priority = .medium
    var trimType: TrimType = .skirting
    var units: Units = .meters
    var shape: RoomShape = .rectangle

    var walls: [Wall] = []
    var openings: [Opening] = []
    var tolerance: Double = 3       // mm

    var corners: [Corner] = []
    var profile: ProfileSpec = ProfileSpec()

    var cutWastePercent: Double = 8
    var stickLength: Double = 2.4
    var jointPositionNote: String = "Hidden side, away from door"

    var joints: [JointPlan] = []
    var ends: [EndItem] = []
    var casings: [Casing] = []

    var cost: CostInputs = CostInputs()
    var install: InstallPlan = InstallPlan()
    var layoutPrefs: LayoutPrefs = LayoutPrefs()

    var defects: [DefectNote] = []
    var markups: [PhotoMarkup] = []
    var signoff: Signoff = Signoff()

    var coverImage: Data? = nil
    var notes: String = ""

    // Convenience
    var unitSymbol: String { units.symbol }
}

// MARK: - Reminder

struct TrimReminder: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: ReminderKind = .buyTrim
    var customTitle: String = ""
    var date: Date = Date().addingTimeInterval(3600)
    var repeatRule: RepeatRule = .none
    var roomTitle: String = ""
    var enabled: Bool = true

    var displayTitle: String {
        kind == .custom ? (customTitle.isEmpty ? "Custom reminder" : customTitle) : kind.label
    }
    var notificationID: String { "trimbuild.reminder.\(id.uuidString)" }
}
