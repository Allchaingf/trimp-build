//
//  AppDataStore.swift
//  TrimBuild
//
//  Single source of truth for rooms + reminders. Persists to JSON in the
//  app's Documents directory (no account, fully local).
//

import Foundation
import SwiftUI
import Combine

final class AppDataStore: ObservableObject {
    @Published var rooms: [Room] = []
    @Published var reminders: [TrimReminder] = []
    @Published var selectedRoomID: UUID?

    // MARK: - Files
    private let roomsFile = "rooms.json"
    private let remindersFile = "reminders.json"

    private var docs: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    init() {
        load()
    }

    // MARK: - Derived
    var selectedRoom: Room? {
        guard let id = selectedRoomID else { return rooms.first }
        return rooms.first(where: { $0.id == id })
    }

    func room(id: UUID?) -> Room? {
        guard let id = id else { return nil }
        return rooms.first(where: { $0.id == id })
    }

    // MARK: - Room CRUD
    func add(_ room: Room) {
        rooms.append(room)
        selectedRoomID = room.id
        saveRooms()
    }

    func update(_ room: Room) {
        guard let idx = rooms.firstIndex(where: { $0.id == room.id }) else { return }
        var updated = room
        updated.updatedAt = Date()
        rooms[idx] = updated
        saveRooms()
    }

    func delete(_ room: Room) {
        rooms.removeAll { $0.id == room.id }
        if selectedRoomID == room.id { selectedRoomID = rooms.first?.id }
        saveRooms()
    }

    func deleteRooms(at offsets: IndexSet) {
        rooms.remove(atOffsets: offsets)
        if let sel = selectedRoomID, !rooms.contains(where: { $0.id == sel }) {
            selectedRoomID = rooms.first?.id
        }
        saveRooms()
    }

    @discardableResult
    func duplicate(_ room: Room) -> Room {
        var copy = room
        copy.id = UUID()
        copy.title = room.title + " (copy)"
        copy.createdAt = Date()
        copy.updatedAt = Date()
        rooms.append(copy)
        selectedRoomID = copy.id
        saveRooms()
        return copy
    }

    // MARK: - Reminder CRUD
    func add(_ reminder: TrimReminder) {
        reminders.append(reminder)
        saveReminders()
    }

    func update(_ reminder: TrimReminder) {
        guard let idx = reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        reminders[idx] = reminder
        saveReminders()
    }

    func delete(_ reminder: TrimReminder) {
        reminders.removeAll { $0.id == reminder.id }
        saveReminders()
    }

    // MARK: - Persistence
    func saveRooms() {
        write(rooms, to: roomsFile)
    }
    func saveReminders() {
        write(reminders, to: remindersFile)
    }

    private func write<T: Encodable>(_ value: T, to file: String) {
        do {
            let data = try JSONEncoder().encode(value)
            try data.write(to: docs.appendingPathComponent(file), options: .atomic)
        } catch {
            print("TrimBuild save error (\(file)): \(error)")
        }
    }

    private func load() {
        if let data = try? Data(contentsOf: docs.appendingPathComponent(roomsFile)),
           let decoded = try? JSONDecoder().decode([Room].self, from: data) {
            rooms = decoded
        }
        if let data = try? Data(contentsOf: docs.appendingPathComponent(remindersFile)),
           let decoded = try? JSONDecoder().decode([TrimReminder].self, from: data) {
            reminders = decoded
        }
        selectedRoomID = rooms.first?.id
    }

    // MARK: - Analytics helpers
    var totalLinearMetres: Double {
        rooms.reduce(0) { $0 + TrimEngine.netLength(walls: $1.walls, openings: $1.openings) }
    }
    var totalCorners: Int { rooms.reduce(0) { $0 + $1.corners.count } }
    var totalDefects: Int { rooms.reduce(0) { $0 + $1.defects.count } }
    var roomsDone: Int { rooms.filter { $0.status == .done }.count }
    var avgWaste: Double {
        let layouts = rooms.map { TrimEngine.computeLayout(for: $0).wastePercent }
        guard !layouts.isEmpty else { return 0 }
        return layouts.reduce(0, +) / Double(layouts.count)
    }
}

// MARK: - Sample factory

enum SampleData {
    static func sampleRoom() -> Room {
        var room = Room(title: "L-Room w/ Door")
        room.projectName = "Apartment 4B"
        room.trimType = .skirting
        room.shape = .lShape
        room.status = .inProgress
        room.priority = .high
        room.walls = [
            Wall(label: "W1", length: 4.2),
            Wall(label: "W2", length: 3.1),
            Wall(label: "W3", length: 2.0),
            Wall(label: "W4", length: 1.4),
            Wall(label: "W5", length: 2.2),
            Wall(label: "W6", length: 1.7)
        ]
        room.openings = [Opening(label: "Door 1", width: 0.9, kind: .door)]
        room.corners = TrimEngine.defaultCorners(shape: .lShape, wallCount: 6)
        room.profile = ProfileSpec(name: "Skirting 100mm", heightMM: 100,
                                   material: .mdf, coverageNote: "Floor base", applied: true)
        room.casings = [Casing(openingLabel: "Door 1", length: 5.1, topMiters: 2, plinthBlock: true)]
        room.ends = [EndItem(kind: .returnToWall, returnCut: 45, endCap: false, count: 2)]
        room.joints = [JointPlan(wallLabel: "W1", type: .scarf, scarfAngle: 30,
                                 positionNote: "Behind sofa line")]
        room.install = InstallPlan(startWall: "W1", direction: "Clockwise",
                                   finishPoint: "Behind door swing",
                                   notes: "Leave last joint at W6 corner.")
        room.notes = "Sample room — pre-filled cut plan to explore the app."
        return room
    }

    static func emptyRoom(title: String, trim: TrimType, units: Units,
                          shape: RoomShape, wallCount: Int) -> Room {
        var room = Room(title: title.isEmpty ? "New Room" : title)
        room.trimType = trim
        room.units = units
        room.shape = shape
        let n = shape == .custom ? max(3, wallCount) : shape.defaultWallCount
        room.walls = (0..<n).map { Wall(label: "W\($0 + 1)", length: 3.0) }
        room.corners = TrimEngine.defaultCorners(shape: shape, wallCount: n)
        return room
    }
}
