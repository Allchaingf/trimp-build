//
//  ProfilesView.swift
//  TrimBuild
//
//  Profiles tab: hub + Profile Setup (#04), Doors & Casing (#09),
//  Material List (#10), Cost Estimate (#11).
//

import SwiftUI

// MARK: - Hub

struct ProfilesHub: View {
    @EnvironmentObject var store: AppDataStore

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TBHeader("Profiles", subtitle: "Profile, casing, materials & cost")

                    if store.rooms.isEmpty {
                        TBCard { EmptyState(icon: "rectangle.grid.1x2.fill",
                                            title: "No rooms yet",
                                            message: "Create a room to set its profile and materials.") }
                    } else {
                        RoomPickerBar(rooms: store.rooms, selection: $store.selectedRoomID)

                        if let room = store.selectedRoom {
                            let layout = TrimEngine.computeLayout(for: room)
                            let mats = TrimEngine.materials(for: room, layout: layout)
                            let cost = TrimEngine.cost(for: room, materials: mats)
                            HStack(spacing: 10) {
                                StatPill(value: room.profile.material.label, caption: room.profile.name, color: TB.secondary, icon: "rectangle.grid.1x2.fill")
                                StatPill(value: "\(mats.sticks)", caption: "Sticks", color: TB.primary, icon: "ruler.fill")
                                StatPill(value: "\(room.cost.currency) \(Int(cost.total))", caption: "Est. total", color: TB.ok, icon: "dollarsign.circle.fill")
                            }

                            VStack(spacing: 10) {
                                navLink("Profile Setup", "Confirm profile & material", "rectangle.grid.1x2.fill", TB.secondary,
                                        ProfileSetupView(roomID: room.id))
                                navLink("Doors & Casing", "Casing around openings", "rectangle.portrait", TB.primary,
                                        DoorsCasingView(roomID: room.id))
                                navLink("Material List", "Full trim material list", "list.bullet.rectangle", TB.working,
                                        MaterialListView(roomID: room.id))
                                navLink("Cost Estimate", "Trim, casing & consumables", "dollarsign.circle.fill", TB.ok,
                                        CostEstimateView(roomID: room.id))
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

// MARK: - #04 Profile Setup

struct ProfileSetupView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Profile Setup", subtitle: "Confirm the trim profile and material")

                // Cross-section preview
                TBCard {
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12).fill(TB.cardAlt).frame(height: 110)
                            ProfileCrossSection(heightMM: room.profile.heightMM, material: room.profile.material)
                                .frame(height: 90)
                        }
                        Text("\(room.profile.name) · \(Int(room.profile.heightMM))mm · \(room.profile.material.label)")
                            .font(.system(size: 12, weight: .bold)).foregroundColor(TB.onCardSub)
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Profile")
                        TBTextField(placeholder: "Profile name", text: $room.profile.name, icon: "rectangle.grid.1x2.fill")
                        FieldLabel(text: "Height (mm)")
                        TBSlider(title: "Height", value: $room.profile.heightMM, range: 40...200, step: 5, suffix: "mm")
                        FieldLabel(text: "Material")
                        WrapSelector(items: TrimMaterial.allCases, selection: $room.profile.material, label: { $0.label })
                        FieldLabel(text: "Coverage")
                        TBTextField(placeholder: "e.g. Wall base, single side", text: $room.profile.coverageNote)
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: room.profile.applied ? "Profile Applied" : "Apply Profile",
                             icon: room.profile.applied ? "checkmark.circle.fill" : "rectangle.grid.1x2.fill") {
                        room.profile.applied = true; save(); toast = "Profile applied"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Profile", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.profile = ProfileSpec(); toast = "Reset"
                        }
                    }
                    NavigationLink(destination: LengthCalculatorView(roomID: roomID)) {
                        NavRow(title: "Open Length Calc", subtitle: "Count linear metres", icon: "function", tint: TB.primary)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Profile Setup").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}

struct ProfileCrossSection: View {
    var heightMM: Double
    var material: TrimMaterial
    var body: some View {
        GeometryReader { geo in
            let h = min(geo.size.height, CGFloat(heightMM / 200) * geo.size.height + 20)
            HStack(alignment: .bottom, spacing: 0) {
                // wall
                Rectangle().fill(TB.onCardMuted.opacity(0.18)).frame(width: 14)
                // profile shape
                Path { p in
                    let w: CGFloat = 26
                    p.move(to: CGPoint(x: 0, y: geo.size.height))
                    p.addLine(to: CGPoint(x: 0, y: geo.size.height - h))
                    p.addQuadCurve(to: CGPoint(x: w, y: geo.size.height - h * 0.5),
                                   control: CGPoint(x: w * 0.4, y: geo.size.height - h))
                    p.addLine(to: CGPoint(x: w, y: geo.size.height))
                    p.closeSubpath()
                }
                .fill(materialColor)
                .frame(width: 26)
                Spacer()
            }
            .padding(.leading, geo.size.width / 2 - 30)
        }
    }
    private var materialColor: Color {
        switch material {
        case .mdf: return TB.primary
        case .wood: return Color(hex: 0xB5743A)
        case .pvc: return TB.working
        case .plaster: return Color(hex: 0xCFD8E3)
        }
    }
}

// MARK: - #09 Doors & Casing

struct DoorsCasingView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    @State private var openingLabel = ""
    @State private var length: Double = 5.0
    @State private var topMiters = 2
    @State private var plinth = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Doors & Casing", subtitle: "Add casing around doors, link to skirting")

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Opening")
                        if room.openings.isEmpty {
                            Text("Add openings in Perimeter Capture, or type a label below.")
                                .font(.system(size: 12)).foregroundColor(TB.onCardMuted)
                            TBTextField(placeholder: "Opening label", text: $openingLabel)
                        } else {
                            ChipPicker(items: room.openings.map { IDString($0.label) },
                                       selection: Binding(get: { IDString(openingLabel.isEmpty ? (room.openings.first?.label ?? "") : openingLabel) },
                                                          set: { openingLabel = $0.value }), label: { $0.value })
                        }
                        FieldLabel(text: "Casing Length (\(room.unitSymbol))")
                        NumberField(placeholder: "Total casing run", value: $length, suffix: room.unitSymbol, icon: "ruler.fill")
                        FieldLabel(text: "Top Miters")
                        TBStepper(title: "45° top miters", value: $topMiters, range: 0...4)
                        Toggle(isOn: $plinth) {
                            Text("Plinth block at base").font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
                        }.toggleStyle(SwitchToggleStyle(tint: TB.primary))
                        TBButton(title: "Add Casing", icon: "plus.circle.fill") {
                            let label = openingLabel.isEmpty ? (room.openings.first?.label ?? "Opening") : openingLabel
                            room.casings.append(Casing(openingLabel: label, length: length, topMiters: topMiters, plinthBlock: plinth))
                            save(); toast = "Casing added"
                        }
                    }
                }

                if !room.casings.isEmpty {
                    SectionTitle(text: "Casings", icon: "list.bullet")
                    ForEach(room.casings) { c in
                        TBCard(padding: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10).fill(TB.primary.opacity(0.16)).frame(width: 40, height: 40)
                                    Image(systemName: "rectangle.portrait").foregroundColor(TB.primary)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(c.openingLabel).font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                    Text("\(tbNum(c.length))\(room.unitSymbol) · \(c.topMiters) miters\(c.plinthBlock ? " · plinth" : "")")
                                        .font(.system(size: 12)).foregroundColor(TB.onCardSub)
                                }
                                Spacer()
                                Button { room.casings.removeAll { $0.id == c.id }; save() } label: {
                                    Image(systemName: "trash").foregroundColor(TB.danger)
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Casing", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            length = 5; topMiters = 2; plinth = false; openingLabel = ""; toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: MaterialListView(roomID: roomID)) {
                        NavRow(title: "Open Material List", subtitle: "Full trim material list", icon: "list.bullet.rectangle", tint: TB.working)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Doors & Casing").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}

// MARK: - #10 Material List

struct MaterialListView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?
    @State private var spareSticks = 0
    @State private var built = false

    var body: some View {
        let layout = TrimEngine.computeLayout(for: room)
        let mats = TrimEngine.materials(for: room, layout: layout)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Material List", subtitle: "Full trim material list")

                TBCard {
                    VStack(spacing: 12) {
                        ResultRow(label: "Trim sticks (\(tbNum(room.stickLength))\(room.unitSymbol))", value: "\(mats.sticks + spareSticks)")
                        Divider().background(TB.divider)
                        ResultRow(label: "Casing", value: "\(tbNum(mats.casingMetres))\(room.unitSymbol)")
                        Divider().background(TB.divider)
                        ResultRow(label: "Caps & joiners", value: "\(mats.capsAndJoiners)")
                        Divider().background(TB.divider)
                        ResultRow(label: "Fixings", value: "\(mats.fixings)")
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(text: "Spare sticks (buffer)")
                        TBStepper(title: "Add spare sticks", value: $spareSticks, range: 0...10)
                    }
                }

                if built {
                    TBCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitleOnCard(text: "Shopping list")
                            bullet("\(mats.sticks + spareSticks) × trim sticks @ \(tbNum(room.stickLength))\(room.unitSymbol)")
                            if mats.casingMetres > 0 { bullet("\(tbNum(mats.casingMetres))\(room.unitSymbol) casing") }
                            bullet("\(mats.capsAndJoiners) caps / joiners")
                            bullet("\(mats.fixings) fixings + adhesive")
                        }
                    }
                    .transition(.opacity)
                }

                VStack(spacing: 10) {
                    TBButton(title: "Build List", icon: "list.bullet.rectangle") {
                        withAnimation(.spring()) { built = true }; toast = "List built"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep List", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            spareSticks = 0; withAnimation { built = false }; toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: CostEstimateView(roomID: roomID)) {
                        NavRow(title: "Open Cost Estimate", subtitle: "Add up the cost", icon: "dollarsign.circle.fill", tint: TB.ok)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Material List").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func bullet(_ s: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(TB.ok).font(.system(size: 13))
            Text(s).font(.system(size: 13, weight: .semibold)).foregroundColor(TB.onCard)
        }
    }
    private func save() { store.update(room) }
}

// MARK: - #11 Cost Estimate

struct CostEstimateView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?
    @State private var calculated = false

    private let currencies = ["USD", "EUR", "GBP", "CAD", "AUD"]

    var body: some View {
        let layout = TrimEngine.computeLayout(for: room)
        let mats = TrimEngine.materials(for: room, layout: layout)
        let cost = TrimEngine.cost(for: room, materials: mats)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Cost Estimate", subtitle: "Add up trim, casing and consumables")

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Currency")
                        ChipPicker(items: currencies.map { IDString($0) },
                                   selection: Binding(get: { IDString(room.cost.currency) }, set: { room.cost.currency = $0.value }),
                                   label: { $0.value })
                        FieldLabel(text: "Trim rate (per stick)")
                        NumberField(placeholder: "Per stick", value: $room.cost.trimRatePerStick, suffix: room.cost.currency, icon: "ruler.fill")
                        FieldLabel(text: "Casing rate (per \(room.unitSymbol))")
                        NumberField(placeholder: "Per metre", value: $room.cost.casingRatePerMetre, suffix: room.cost.currency, icon: "rectangle.portrait")
                        FieldLabel(text: "Consumables (fixings, glue)")
                        NumberField(placeholder: "Total", value: $room.cost.consumables, suffix: room.cost.currency, icon: "drop.fill")
                    }
                }

                TBCard {
                    VStack(spacing: 12) {
                        ResultRow(label: "Trim (\(mats.sticks) sticks)", value: money(cost.trim))
                        ResultRow(label: "Casing (\(tbNum(mats.casingMetres))\(room.unitSymbol))", value: money(cost.casing))
                        ResultRow(label: "Consumables", value: money(cost.consumables))
                        Divider().background(TB.divider)
                        ResultRow(label: "Subtotal", value: money(cost.subtotal))
                        ResultRow(label: "Reserve (10%)", value: money(cost.reserve))
                        Divider().background(TB.divider)
                        ResultRow(label: "TOTAL", value: money(cost.total), highlight: true)
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Calculate Cost", icon: "dollarsign.circle.fill") {
                        withAnimation(.spring()) { calculated = true }; save(); toast = "Total: \(money(cost.total))"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Estimate", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.cost = CostInputs(); toast = "Reset rates"
                        }
                    }
                    NavigationLink(destination: LayoutBoardView(roomID: roomID)) {
                        NavRow(title: "Open Layout Board", subtitle: "See the whole plan", icon: "square.grid.3x3.fill", tint: TB.working)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Cost Estimate").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func money(_ d: Double) -> String { "\(room.cost.currency) \(String(format: "%.2f", d))" }
    private func save() { store.update(room) }
}
