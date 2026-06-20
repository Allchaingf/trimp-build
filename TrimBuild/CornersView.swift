//
//  CornersView.swift
//  TrimBuild
//
//  Corners tab: hub + Corner Map (#03), Joints & Scarf (#07), Returns & Ends (#08).
//

import SwiftUI

// MARK: - Hub

struct CornersHub: View {
    @EnvironmentObject var store: AppDataStore

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TBHeader("Corners", subtitle: "Miters, joints, returns & ends")

                    if store.rooms.isEmpty {
                        TBCard { EmptyState(icon: "arrow.down.right.and.arrow.up.left",
                                            title: "No rooms yet",
                                            message: "Create a room in the Rooms tab to map its corners.") }
                    } else {
                        RoomPickerBar(rooms: store.rooms, selection: $store.selectedRoomID)

                        if let room = store.selectedRoom {
                            let interior = room.corners.filter { $0.type == .interior }.count
                            let exterior = room.corners.count - interior
                            HStack(spacing: 10) {
                                StatPill(value: "\(room.corners.count)", caption: "Corners", color: TB.primary, icon: "arrow.down.right.and.arrow.up.left")
                                StatPill(value: "\(interior)", caption: "Interior", color: TB.primary, icon: "arrow.down.right.and.arrow.up.left")
                                StatPill(value: "\(exterior)", caption: "Exterior", color: TB.secondary, icon: "arrow.up.left.and.arrow.down.right")
                            }

                            TBCard {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14).fill(TB.cardAlt)
                                    CornerMapCanvas(room: room, selectedCornerID: nil, onTapCorner: { _ in }).padding(14)
                                }.frame(height: 200)
                            }

                            VStack(spacing: 10) {
                                navLink("Corner Map", "Set each miter & direction", "arrow.down.right.and.arrow.up.left", TB.primary,
                                        CornerMapView(roomID: room.id))
                                navLink("Joints & Scarf", "Plan joints on long walls", "arrow.triangle.merge", TB.secondary,
                                        JointsScarfView(roomID: room.id))
                                navLink("Returns & Ends", "Finish open ends", "arrow.uturn.left", TB.working,
                                        ReturnsEndsView(roomID: room.id))
                            }
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
            }
            .background(TB.bgGradient.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func navLink<D: View>(_ t: String, _ s: String, _ i: String, _ c: Color, _ d: D) -> some View {
        NavigationLink(destination: d) { NavRow(title: t, subtitle: s, icon: i, tint: c) }
            .buttonStyle(PressableStyle())
    }
}

// MARK: - #03 Corner Map

struct CornerMapView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var selectedID: UUID?
    @State private var toast: String?

    private var selectedIndex: Int? {
        guard let id = selectedID else { return nil }
        return room.corners.firstIndex { $0.id == id }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Corner Map", subtitle: "Map corners and their miter cuts")

                TBCard {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(TB.cardAlt)
                        CornerMapCanvas(room: room, selectedCornerID: selectedID) { corner in
                            withAnimation(.spring()) { selectedID = corner.id }
                        }.padding(16)
                    }
                    .frame(height: 250)
                }

                Text("Tap a numbered corner to edit its miter.")
                    .font(.system(size: 12)).foregroundColor(TB.subtitleText)

                if let idx = selectedIndex {
                    TBCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("Corner \(room.corners[idx].number)")
                                    .font(.system(size: 18, weight: .heavy)).foregroundColor(TB.onCard)
                                Spacer()
                                StatusBadge(text: room.corners[idx].type.label,
                                            color: room.corners[idx].type.color,
                                            icon: room.corners[idx].type.icon)
                            }
                            FieldLabel(text: "Type")
                            WrapSelector(items: CornerType.allCases, selection: $room.corners[idx].type, label: { $0.label })
                            TBSlider(title: "Miter Angle", value: $room.corners[idx].miterAngle, range: 0...90, step: 0.5, suffix: "°")
                            FieldLabel(text: "Direction")
                            WrapSelector(items: MiterDirection.allCases, selection: $room.corners[idx].direction, label: { $0.label })
                        }
                    }
                } else {
                    TBCard { Text("No corner selected.").font(.system(size: 13)).foregroundColor(TB.onCardMuted) }
                }

                // All corners list
                SectionTitle(text: "All corners", icon: "list.bullet")
                ForEach(room.corners.indices, id: \.self) { i in
                    Button { withAnimation { selectedID = room.corners[i].id } } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(room.corners[i].type.color).frame(width: 34, height: 34)
                                Text("\(room.corners[i].number)").font(.system(size: 14, weight: .black)).foregroundColor(TB.onPrimary)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.corners[i].type.label).font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                Text("\(tbNum(room.corners[i].miterAngle))° · \(room.corners[i].direction.label)")
                                    .font(.system(size: 12)).foregroundColor(TB.onCardSub)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(TB.onCardMuted)
                        }
                        .padding(12).background(TB.card).cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .stroke(room.corners[i].id == selectedID ? TB.primary : TB.cardBorder.opacity(0.5),
                                    lineWidth: room.corners[i].id == selectedID ? 1.6 : 1))
                    }.buttonStyle(PressableStyle())
                }

                VStack(spacing: 10) {
                    TBButton(title: "Set Corners", icon: "checkmark.circle.fill") { save(); toast = "Corners saved" }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Corners", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.corners = TrimEngine.defaultCorners(shape: room.shape, wallCount: room.walls.count)
                            selectedID = nil; toast = "Reset to defaults"
                        }
                    }
                    NavigationLink(destination: ProfileSetupView(roomID: roomID)) {
                        NavRow(title: "Open Profile Setup", subtitle: "Confirm profile & material", icon: "rectangle.grid.1x2.fill", tint: TB.secondary)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Corner Map").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear {
            if let r = store.room(id: roomID) {
                room = r
                if room.corners.isEmpty {
                    room.corners = TrimEngine.defaultCorners(shape: room.shape, wallCount: room.walls.count)
                }
                selectedID = room.corners.first?.id
            }
        }
    }

    private func save() { store.update(room) }
}

// MARK: - #07 Joints & Scarf

struct JointsScarfView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    @State private var wall = ""
    @State private var type: JointType = .scarf
    @State private var angle: Double = 30
    @State private var position = "Mid-wall, away from sightline"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Joints & Scarf", subtitle: "Plan joints on long walls")

                // long-wall hint
                TBCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitleOnCard(text: "Walls longer than a stick (\(tbNum(room.stickLength))\(room.unitSymbol))")
                        let longWalls = room.walls.filter { $0.length > room.stickLength }
                        if longWalls.isEmpty {
                            Text("No walls need a scarf joint.").font(.system(size: 12)).foregroundColor(TB.onCardMuted)
                        } else {
                            ForEach(longWalls) { w in
                                HStack {
                                    Image(systemName: "arrow.triangle.merge").foregroundColor(TB.secondary)
                                    Text("\(w.label): \(tbNum(w.length))\(room.unitSymbol) — needs \(Int(ceil(w.length / room.stickLength)) - 1) joint(s)")
                                        .font(.system(size: 12, weight: .semibold)).foregroundColor(TB.onCardSub)
                                }
                            }
                        }
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Wall")
                        if room.walls.isEmpty {
                            Text("Add walls first.").font(.system(size: 12)).foregroundColor(TB.onCardMuted)
                        } else {
                            ChipPicker(items: room.walls.map { IDString($0.label) },
                                       selection: Binding(get: { IDString(wall.isEmpty ? (room.walls.first?.label ?? "") : wall) },
                                                          set: { wall = $0.value }), label: { $0.value })
                        }
                        FieldLabel(text: "Joint Type")
                        WrapSelector(items: JointType.allCases, selection: $type, label: { $0.label })
                        TBSlider(title: "Scarf Angle", value: $angle, range: 0...60, step: 1, suffix: "°")
                        FieldLabel(text: "Position")
                        TBTextField(placeholder: "Where the joint hides", text: $position)
                        TBButton(title: "Add Joint", icon: "plus.circle.fill") {
                            let w = wall.isEmpty ? (room.walls.first?.label ?? "W1") : wall
                            room.joints.append(JointPlan(wallLabel: w, type: type, scarfAngle: angle, positionNote: position))
                            save(); toast = "Joint added"
                        }
                    }
                }

                if !room.joints.isEmpty {
                    SectionTitle(text: "Planned joints", icon: "list.bullet")
                    ForEach(room.joints) { j in
                        TBCard(padding: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10).fill(TB.secondary.opacity(0.18)).frame(width: 40, height: 40)
                                    Image(systemName: "arrow.triangle.merge").foregroundColor(TB.secondary)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(j.wallLabel) · \(j.type.label)").font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                    Text("\(tbNum(j.scarfAngle))° · \(j.positionNote)").font(.system(size: 12)).foregroundColor(TB.onCardSub).lineLimit(2)
                                }
                                Spacer()
                                Button { room.joints.removeAll { $0.id == j.id }; save() } label: {
                                    Image(systemName: "trash").foregroundColor(TB.danger)
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Set Joints", icon: "checkmark.circle.fill") { save(); toast = "Joints saved" }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Joints", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.joints = []; save(); toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: ReturnsEndsView(roomID: roomID)) {
                        NavRow(title: "Open Returns & Ends", subtitle: "Finish open ends", icon: "arrow.uturn.left", tint: TB.working)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Joints & Scarf").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}

// MARK: - #08 Returns & Ends

struct ReturnsEndsView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    @State private var kind: EndKind = .returnToWall
    @State private var returnCut: Double = 45
    @State private var endCap = false
    @State private var count = 1

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Returns & Ends", subtitle: "Finish open ends with returns or caps")

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "End Type")
                        WrapSelector(items: EndKind.allCases, selection: $kind, label: { $0.label })
                        TBSlider(title: "Return Cut", value: $returnCut, range: 0...90, step: 1, suffix: "°")
                        Toggle(isOn: $endCap) {
                            Text("Use end cap").font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
                        }.toggleStyle(SwitchToggleStyle(tint: TB.primary))
                        TBStepper(title: "Count", value: $count, range: 1...20)
                        TBButton(title: "Add End", icon: "plus.circle.fill") {
                            room.ends.append(EndItem(kind: kind, returnCut: returnCut, endCap: endCap, count: count))
                            save(); toast = "End added"
                        }
                    }
                }

                if !room.ends.isEmpty {
                    SectionTitle(text: "Configured ends", icon: "list.bullet")
                    ForEach(room.ends) { e in
                        TBCard(padding: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10).fill(TB.working.opacity(0.18)).frame(width: 40, height: 40)
                                    Image(systemName: "arrow.uturn.left").foregroundColor(TB.working)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(e.kind.label) ×\(e.count)").font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                    Text("Cut \(tbNum(e.returnCut))°\(e.endCap ? " · capped" : "")").font(.system(size: 12)).foregroundColor(TB.onCardSub)
                                }
                                Spacer()
                                Button { room.ends.removeAll { $0.id == e.id }; save() } label: {
                                    Image(systemName: "trash").foregroundColor(TB.danger)
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Set Ends", icon: "checkmark.circle.fill") { save(); toast = "Ends saved" }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Ends", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.ends = []; save(); toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: DoorsCasingView(roomID: roomID)) {
                        NavRow(title: "Open Doors & Casing", subtitle: "Add casing around openings", icon: "rectangle.portrait", tint: TB.secondary)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Returns & Ends").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}
