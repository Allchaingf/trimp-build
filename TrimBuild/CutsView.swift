//
//  CutsView.swift
//  TrimBuild
//
//  Cuts tab: hub + Length Calculator (#05) and Cut List & Stick Layout (#06).
//

import SwiftUI

// MARK: - Hub

struct CutsHub: View {
    @EnvironmentObject var store: AppDataStore

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TBHeader("Cuts", subtitle: "Linear metres & stick layout")

                    if store.rooms.isEmpty {
                        TBCard { EmptyState(icon: "scissors",
                                            title: "No rooms yet",
                                            message: "Create a room to calculate length and build a cut list.") }
                    } else {
                        RoomPickerBar(rooms: store.rooms, selection: $store.selectedRoomID)

                        if let room = store.selectedRoom {
                            let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
                            let total = TrimEngine.totalWithWaste(net: net, wastePercent: room.cutWastePercent)
                            let layout = TrimEngine.computeLayout(for: room)
                            HStack(spacing: 10) {
                                StatPill(value: "\(tbNum(total))\(room.unitSymbol)", caption: "With waste", color: TB.primary, icon: "function")
                                StatPill(value: "\(layout.stickCount)", caption: "Sticks", color: TB.working, icon: "ruler.fill")
                                StatPill(value: "\(tbNum(layout.wastePercent))%", caption: "Offcut", color: TB.attention, icon: "scissors")
                            }

                            VStack(spacing: 10) {
                                navLink("Length Calculator", "Count linear metres + waste", "function", TB.primary,
                                        LengthCalculatorView(roomID: room.id))
                                navLink("Cut List & Sticks", "Pack sticks, hide joints", "scissors", TB.primary,
                                        CutListView(roomID: room.id))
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

// MARK: - #05 Length Calculator

struct LengthCalculatorView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?
    @State private var calculated = false

    var body: some View {
        let perim = TrimEngine.perimeter(room.walls)
        let openings = TrimEngine.openingsTotal(room.openings)
        let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
        let total = TrimEngine.totalWithWaste(net: net, wastePercent: room.cutWastePercent)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Length Calculator", subtitle: "Count linear metres including cut waste")

                TBCard {
                    VStack(spacing: 12) {
                        ResultRow(label: "Perimeter", value: "\(tbNum(perim))\(room.unitSymbol)")
                        ResultRow(label: "Openings subtract", value: "-\(tbNum(openings))\(room.unitSymbol)")
                        Divider().background(TB.divider)
                        ResultRow(label: "Net length", value: "\(tbNum(net))\(room.unitSymbol)")
                        ResultRow(label: "Cut waste (+\(tbNum(room.cutWastePercent))%)", value: "+\(tbNum(total - net))\(room.unitSymbol)")
                        Divider().background(TB.divider)
                        ResultRow(label: "Total length", value: "\(tbNum(total))\(room.unitSymbol)", highlight: true)
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(text: "Cut Waste %")
                        TBSlider(title: "Waste allowance", value: $room.cutWastePercent, range: 0...25, step: 1, suffix: "%")
                        Text("Extra material for miters & mistakes. 8–10% is typical.")
                            .font(.system(size: 11)).foregroundColor(TB.onCardMuted)
                    }
                }

                if calculated {
                    TBCard {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.seal.fill").foregroundColor(TB.ok).font(.system(size: 22))
                            Text("Order \(tbNum(total))\(room.unitSymbol) of \(room.trimType.short.lowercased()).")
                                .font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                        }
                    }.transition(.opacity)
                }

                VStack(spacing: 10) {
                    TBButton(title: "Calculate Length", icon: "function") {
                        withAnimation(.spring()) { calculated = true }; save(); toast = "Total: \(tbNum(total))\(room.unitSymbol)"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Calc", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.cutWastePercent = 8; withAnimation { calculated = false }; toast = "Reset"
                        }
                    }
                    NavigationLink(destination: CutListView(roomID: roomID)) {
                        NavRow(title: "Open Cut List", subtitle: "Lay cuts onto sticks", icon: "scissors", tint: TB.primary)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Length Calc").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}

// MARK: - #06 Cut List & Stick Layout

struct CutListView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?
    @State private var built = false

    var body: some View {
        let layout = TrimEngine.computeLayout(for: room)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Cut List & Sticks", subtitle: "Lay cuts onto sticks, hide the joints")

                HStack(spacing: 10) {
                    StatPill(value: "\(layout.stickCount)", caption: "Sticks", color: TB.primary, icon: "ruler.fill")
                    StatPill(value: "\(layout.totalJoints)", caption: "Joints", color: TB.secondary, icon: "arrow.triangle.merge")
                    StatPill(value: "\(tbNum(layout.wastePercent))%", caption: "Offcut", color: TB.attention, icon: "scissors")
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Stick Length (\(room.unitSymbol))")
                        NumberField(placeholder: "Stock length", value: $room.stickLength, suffix: room.unitSymbol, icon: "ruler.fill")
                        FieldLabel(text: "Joint Position")
                        TBTextField(placeholder: "Where joints hide", text: $room.jointPositionNote, icon: "eye.slash.fill")
                        HStack {
                            FieldLabel(text: "Pieces")
                            Spacer()
                            Text("\(layout.sticks.flatMap { $0 }.count)").font(.system(size: 14, weight: .heavy)).foregroundColor(TB.onCard)
                        }
                        HStack {
                            FieldLabel(text: "Total offcut")
                            Spacer()
                            Text("\(tbNum(layout.totalOffcut))\(room.unitSymbol)").font(.system(size: 14, weight: .heavy)).foregroundColor(TB.attention)
                        }
                    }
                }

                if built {
                    TBCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitleOnCard(text: "Stick layout")
                            StickBars(layout: layout, unit: room.unitSymbol)
                            HStack(spacing: 6) {
                                Circle().fill(TB.primary).frame(width: 9, height: 9)
                                Text("piece").font(.system(size: 10)).foregroundColor(TB.onCardSub)
                                Circle().fill(TB.jointMark.opacity(0.5)).frame(width: 9, height: 9)
                                Text("offcut").font(.system(size: 10)).foregroundColor(TB.onCardSub)
                            }
                        }
                    }.transition(.opacity)
                }

                VStack(spacing: 10) {
                    TBButton(title: "Build Cut List", icon: "scissors") {
                        withAnimation(.spring()) { built = true }; save()
                        toast = "\(layout.stickCount) sticks · \(tbNum(layout.wastePercent))% waste"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Cuts", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.stickLength = 2.4; room.jointPositionNote = "Hidden side, away from door"
                            withAnimation { built = false }; toast = "Reset"
                        }
                    }
                    NavigationLink(destination: JointsScarfView(roomID: roomID)) {
                        NavRow(title: "Open Joints & Scarf", subtitle: "Plan joints on long walls", icon: "arrow.triangle.merge", tint: TB.secondary)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Cut List").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}
