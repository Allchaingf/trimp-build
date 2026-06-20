//
//  RoomsView.swift
//  TrimBuild
//
//  Rooms tab: hub, room detail (#15), and room-scoped screens:
//  Perimeter Capture (#01), Photo Markup (#02), Defect Note (#14),
//  Layout Board (#12), Install Sequence (#13), Approval Signoff (#16).
//

import SwiftUI

// MARK: - Helpers

func tbDate(_ d: Date) -> String {
    let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none
    return f.string(from: d)
}
func tbNum(_ d: Double) -> String { d == d.rounded() ? String(Int(d)) : String(format: "%.2f", d) }

// MARK: - Rooms hub

struct RoomsHub: View {
    @EnvironmentObject var store: AppDataStore
    @State private var showSettings = false
    @State private var showNewRoom = false

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TBHeader("Rooms", subtitle: "Trace, measure & plan each room") {
                        CircleIconButton(icon: "gearshape.fill") { showSettings = true }
                    }

                    // Analytics
                    HStack(spacing: 10) {
                        StatPill(value: "\(store.rooms.count)", caption: "Rooms", color: TB.working, icon: "square.grid.2x2.fill")
                        StatPill(value: "\(tbNum(store.totalLinearMetres))", caption: "Total run", color: TB.primary, icon: "ruler.fill")
                        StatPill(value: "\(store.totalCorners)", caption: "Corners", color: TB.secondary, icon: "arrow.down.right.and.arrow.up.left")
                    }

                    TBButton(title: "New Room", icon: "plus.circle.fill") { showNewRoom = true }

                    SectionTitle(text: "Your Rooms", icon: "house.fill")

                    if store.rooms.isEmpty {
                        TBCard {
                            EmptyState(icon: "square.dashed",
                                       title: "No rooms yet",
                                       message: "Create a room to start tracing the perimeter and planning cuts.")
                        }
                    } else {
                        ForEach(store.rooms) { room in
                            NavigationLink(destination: RoomDetailView(roomID: room.id)) {
                                RoomCard(room: room)
                            }.buttonStyle(PressableStyle())
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .tabBarPadding()
            }
            .background(TB.bgGradient.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showNewRoom) { NewRoomSheet() }
    }
}

struct RoomCard: View {
    var room: Room
    var body: some View {
        let layout = TrimEngine.computeLayout(for: room)
        let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(TB.cardAlt).frame(width: 70, height: 70)
                LayoutCanvas(room: room).frame(width: 64, height: 64)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(room.title).font(.system(size: 16, weight: .heavy)).foregroundColor(TB.onCard).lineLimit(1)
                Text("\(room.trimType.short) · \(tbNum(net))\(room.unitSymbol) · \(layout.stickCount) sticks")
                    .font(.system(size: 12)).foregroundColor(TB.onCardSub).lineLimit(1)
                HStack(spacing: 6) {
                    StatusBadge(text: room.status.label, color: room.status.color, icon: room.status.icon)
                    StatusBadge(text: "\(room.corners.count) corners", color: TB.primary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(TB.onCardMuted)
        }
        .padding(12)
        .background(TB.card)
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(TB.cardBorder.opacity(0.5), lineWidth: 1))
        .shadow(color: TB.shadow, radius: 8, y: 5)
    }
}

// MARK: - New room sheet

struct NewRoomSheet: View {
    @EnvironmentObject var store: AppDataStore
    @Environment(\.presentationMode) var presentationMode
    @AppStorage("defaultTrimType") private var defTrim = TrimType.skirting.rawValue
    @AppStorage("defaultUnits") private var defUnits = Units.meters.rawValue
    @AppStorage("defaultCurrency") private var defCurrency = "USD"
    @AppStorage("defaultStickLength") private var defStick = 2.4
    @AppStorage("defaultCutWaste") private var defWaste = 8.0

    @State private var title = ""
    @State private var trim: TrimType = .skirting
    @State private var units: Units = .meters
    @State private var shape: RoomShape = .rectangle
    @State private var wallCount = 4
    @State private var priority: Priority = .medium

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                  VStack(alignment: .leading, spacing: 16) {
                    Group {
                        FieldLabel(text: "Room Title")
                        TBCard(padding: 10) { TBTextField(placeholder: "e.g. Living Room", text: $title, icon: "house.fill") }

                        FieldLabel(text: "Trim Type")
                        ChipPicker(items: TrimType.allCases, selection: $trim, label: { $0.title }, icon: { $0.icon })

                        FieldLabel(text: "Room Shape")
                        ChipPicker(items: RoomShape.allCases, selection: $shape, label: { $0.label })
                            .onChange(of: shape) { v in wallCount = v.defaultWallCount }
                    }
                    Group {
                        TBCard {
                            VStack(spacing: 12) {
                                TBStepper(title: "Wall Count", value: $wallCount, range: 3...12)
                            }
                        }

                        FieldLabel(text: "Units")
                        WrapSelector(items: Units.allCases, selection: $units, label: { $0.label })

                        FieldLabel(text: "Priority")
                        WrapSelector(items: Priority.allCases, selection: $priority, label: { $0.label })
                    }
                  }

                    TBButton(title: "Create Room", icon: "checkmark.circle.fill") {
                        var r = SampleData.emptyRoom(title: title.isEmpty ? "New Room" : title,
                                                     trim: trim, units: units, shape: shape, wallCount: wallCount)
                        r.priority = priority
                        r.stickLength = defStick
                        r.cutWastePercent = defWaste
                        r.cost.currency = defCurrency
                        store.add(r)
                        presentationMode.wrappedValue.dismiss()
                    }
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .background(TB.bgGradient.ignoresSafeArea())
            .navigationTitle("New Room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                        .foregroundColor(TB.primary)
                }
            }
            .onAppear {
                trim = TrimType(rawValue: defTrim) ?? .skirting
                units = Units(rawValue: defUnits) ?? .meters
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Room detail (#15)

struct RoomDetailView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?
    @State private var loaded = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Hero
                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(room.title).font(.system(size: 20, weight: .heavy)).foregroundColor(TB.onCard)
                            Spacer()
                            StatusBadge(text: room.status.label, color: room.status.color, icon: room.status.icon)
                        }
                        ZStack {
                            RoundedRectangle(cornerRadius: 14).fill(TB.cardAlt).frame(height: 150)
                            LayoutCanvas(room: room).padding(10)
                        }
                        let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
                        let layout = TrimEngine.computeLayout(for: room)
                        HStack(spacing: 10) {
                            miniStat("\(tbNum(net))\(room.unitSymbol)", "Total length")
                            miniStat("\(room.corners.count)", "Corners")
                            miniStat("\(layout.stickCount)", "Sticks")
                        }
                    }
                }

                // Status + notes editor
                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Status")
                        WrapSelector(items: RoomStatus.allCases, selection: $room.status, label: { $0.label })
                        FieldLabel(text: "Notes")
                        ZStack(alignment: .topLeading) {
                            if room.notes.isEmpty {
                                Text("Add a note…").foregroundColor(TB.onCardMuted)
                                    .font(.system(size: 14)).padding(.top, 8).padding(.leading, 4)
                            }
                            TextEditor(text: $room.notes)
                                .frame(height: 80)
                                .foregroundColor(TB.onCard)
                                .background(Color.clear)
                        }
                        .padding(8).background(TB.cardAlt).cornerRadius(12)
                        HStack(spacing: 10) {
                            TBButton(title: "Update Room", icon: "checkmark.circle.fill") {
                                store.update(room); toast = "Room updated"
                            }
                            TBButton(title: "Duplicate", icon: "doc.on.doc", kind: .secondary, fullWidth: false) {
                                let copy = store.duplicate(room); toast = "Duplicated \(copy.title)"
                            }
                        }
                    }
                }

                // Workspace links
                SectionTitle(text: "Workspace", icon: "square.grid.2x2.fill")
                VStack(spacing: 10) {
                    link("Perimeter Capture", "Wall lengths & openings", "ruler.fill", TB.primary,
                         PerimeterCaptureView(roomID: roomID))
                    link("Room Photo Markup", "Mark obstacles & pipes", "photo.fill", TB.working,
                         RoomPhotoMarkupView(roomID: roomID))
                    link("Corner Map", "Miters & directions", "arrow.down.right.and.arrow.up.left", TB.primary,
                         CornerMapView(roomID: roomID))
                    link("Profile Setup", "Profile & material", "rectangle.grid.1x2.fill", TB.secondary,
                         ProfileSetupView(roomID: roomID))
                    link("Length Calculator", "Linear metres + waste", "function", TB.primary,
                         LengthCalculatorView(roomID: roomID))
                    link("Cut List & Sticks", "Pack sticks, hide joints", "scissors", TB.primary,
                         CutListView(roomID: roomID))
                    link("Layout Board", "Whole trim run plan", "square.grid.3x3.fill", TB.working,
                         LayoutBoardView(roomID: roomID))
                    link("Install Sequence", "Order & last joint", "list.number", TB.secondary,
                         InstallSequenceView(roomID: roomID))
                    link("Defect & Fit Note", "Log gaps & bad miters", "exclamationmark.triangle.fill", TB.danger,
                         DefectNoteView(roomID: roomID))
                    link("Approval Signoff", "Review & sign", "checkmark.seal.fill", TB.ok,
                         ApprovalSignoffView(roomID: roomID))
                }
            }
            .padding(.horizontal, 20).padding(.top, 8)
            .tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Room Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r; loaded = true } }
    }

    private func miniStat(_ v: String, _ c: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.system(size: 16, weight: .heavy)).foregroundColor(TB.primary).minimumScaleFactor(0.6).lineLimit(1)
            Text(c).font(.system(size: 10, weight: .semibold)).foregroundColor(TB.onCardMuted)
        }.frame(maxWidth: .infinity).padding(.vertical, 8).background(TB.cardAlt).cornerRadius(12)
    }

    private func link<D: View>(_ title: String, _ sub: String, _ icon: String, _ tint: Color, _ dest: D) -> some View {
        NavigationLink(destination: dest) { NavRow(title: title, subtitle: sub, icon: icon, tint: tint) }
            .buttonStyle(PressableStyle())
    }
}

// MARK: - #01 Perimeter Capture

struct PerimeterCaptureView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Perimeter Capture", subtitle: "Enter wall lengths and openings")

                let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
                HStack(spacing: 10) {
                    StatPill(value: "\(tbNum(TrimEngine.perimeter(room.walls)))\(room.unitSymbol)", caption: "Perimeter", color: TB.working, icon: "ruler.fill")
                    StatPill(value: "\(tbNum(net))\(room.unitSymbol)", caption: "Net run", color: TB.primary, icon: "scissors")
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(text: "Project / Room")
                        TBTextField(placeholder: "Room", text: $room.title, icon: "house.fill")
                        FieldLabel(text: "Trim Type")
                        ChipPicker(items: TrimType.allCases, selection: $room.trimType, label: { $0.short }, icon: { $0.icon })
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            FieldLabel(text: "Wall Lengths (\(room.unitSymbol))")
                            Spacer()
                            Button { addWall() } label: {
                                Image(systemName: "plus.circle.fill").foregroundColor(TB.primary).font(.system(size: 22))
                            }.buttonStyle(PressableStyle())
                        }
                        ForEach(room.walls.indices, id: \.self) { i in
                            HStack(spacing: 8) {
                                Text(room.walls[i].label).font(.system(size: 13, weight: .bold))
                                    .foregroundColor(TB.onCardSub).frame(width: 34, alignment: .leading)
                                NumberField(placeholder: "0", value: $room.walls[i].length, suffix: room.unitSymbol)
                                Button { removeWall(i) } label: {
                                    Image(systemName: "trash").foregroundColor(TB.danger).font(.system(size: 16))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            FieldLabel(text: "Openings (\(room.unitSymbol))")
                            Spacer()
                            Button { addOpening() } label: {
                                Image(systemName: "plus.circle.fill").foregroundColor(TB.primary).font(.system(size: 22))
                            }.buttonStyle(PressableStyle())
                        }
                        if room.openings.isEmpty {
                            Text("No openings — full perimeter.").font(.system(size: 12)).foregroundColor(TB.onCardMuted)
                        }
                        ForEach(room.openings.indices, id: \.self) { i in
                            VStack(spacing: 8) {
                                HStack(spacing: 8) {
                                    TBTextField(placeholder: "Label", text: $room.openings[i].label)
                                    Button { removeOpening(i) } label: {
                                        Image(systemName: "trash").foregroundColor(TB.danger).font(.system(size: 16))
                                    }.buttonStyle(PressableStyle())
                                }
                                NumberField(placeholder: "Width", value: $room.openings[i].width, suffix: room.unitSymbol, icon: "rectangle.portrait")
                                ChipPicker(items: OpeningKind.allCases, selection: $room.openings[i].kind, label: { $0.label }, icon: { $0.icon })
                            }
                            .padding(10).background(TB.cardAlt).cornerRadius(12)
                        }
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(text: "Tolerance (mm)")
                        NumberField(placeholder: "3", value: $room.tolerance, suffix: "mm", icon: "slider.horizontal.3")
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Lock Perimeter", icon: "lock.fill") {
                        if room.status == .planned { room.status = .inProgress }
                        save(); toast = "Perimeter locked"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Measure", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) { clear() }
                    }
                    NavigationLink(destination: CornerMapView(roomID: roomID)) {
                        NavRow(title: "Open Corner Map", subtitle: "Set miters for each corner", icon: "arrow.down.right.and.arrow.up.left")
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Perimeter").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func addWall() {
        room.walls.append(Wall(label: "W\(room.walls.count + 1)", length: 3.0))
    }
    private func removeWall(_ i: Int) {
        guard room.walls.indices.contains(i) else { return }
        room.walls.remove(at: i)
        for (idx, _) in room.walls.enumerated() { room.walls[idx].label = "W\(idx + 1)" }
    }
    private func addOpening() {
        room.openings.append(Opening(label: "Opening \(room.openings.count + 1)", width: 0.9, kind: .door))
    }
    private func removeOpening(_ i: Int) {
        guard room.openings.indices.contains(i) else { return }
        room.openings.remove(at: i)
    }
    private func clear() {
        room.walls = (0..<room.shape.defaultWallCount).map { Wall(label: "W\($0 + 1)", length: 3.0) }
        room.openings = []
        room.tolerance = 3
        toast = "Fields cleared"
    }
    private func save() { store.update(room) }
}

// MARK: - #02 Room Photo Markup

struct RoomPhotoMarkupView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    // draft markup
    @State private var photo: Data?
    @State private var area = "Wall base"
    @State private var severity = 2
    @State private var caption = ""
    @State private var showSourceSheet = false
    @State private var showPicker = false
    @State private var pickerSource: UIImagePickerController.SourceType = .photoLibrary

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Photo Markup", subtitle: "Photo the run and mark obstacles")

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            PhotoThumb(data: photo, size: 84)
                            VStack(alignment: .leading, spacing: 8) {
                                TBButton(title: photo == nil ? "Add Photo" : "Replace Photo",
                                         icon: "camera.fill", kind: .secondary) { showSourceSheet = true }
                                Text("Mark pipes, bulges, existing trim").font(.system(size: 11)).foregroundColor(TB.onCardMuted)
                            }
                        }
                        FieldLabel(text: "Mark Area")
                        ChipPicker(items: ["Wall base", "Pipe", "Bulge", "Corner", "Outlet"].map { IDString($0) },
                                   selection: Binding(get: { IDString(area) }, set: { area = $0.value }), label: { $0.value })
                        FieldLabel(text: "Severity")
                        TBStepper(title: "Severity (1–5)", value: $severity, range: 1...5)
                        FieldLabel(text: "Caption")
                        TBTextField(placeholder: "Describe the obstacle", text: $caption)

                        TBButton(title: "Pin Markup", icon: "mappin.circle.fill") {
                            let m = PhotoMarkup(caption: caption, area: area, severity: severity, photo: photo)
                            room.markups.append(m); save()
                            caption = ""; photo = nil; severity = 2
                            toast = "Markup pinned"
                        }
                    }
                }

                if !room.markups.isEmpty {
                    SectionTitle(text: "Pinned markups", icon: "mappin.and.ellipse")
                    ForEach(room.markups) { m in
                        TBCard(padding: 12) {
                            HStack(spacing: 12) {
                                PhotoThumb(data: m.photo, size: 56)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(m.area).font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                    if !m.caption.isEmpty {
                                        Text(m.caption).font(.system(size: 12)).foregroundColor(TB.onCardSub).lineLimit(2)
                                    }
                                    StatusBadge(text: "Severity \(m.severity)", color: severityColor(m.severity))
                                }
                                Spacer()
                                Button { delete(m) } label: {
                                    Image(systemName: "trash").foregroundColor(TB.danger)
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    TBButton(title: "Keep Markup", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                    TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                        caption = ""; photo = nil; area = "Wall base"; severity = 2; toast = "Cleared"
                    }
                }
                NavigationLink(destination: CornerMapView(roomID: roomID)) {
                    NavRow(title: "Open Corner Map", subtitle: "Set miters for each corner", icon: "arrow.down.right.and.arrow.up.left")
                }.buttonStyle(PressableStyle())
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Photo Markup").navigationBarTitleDisplayMode(.inline)
        .actionSheet(isPresented: $showSourceSheet) {
            PhotoSourceSheet.actionSheet(
                onCamera: { pickerSource = .camera; showPicker = true },
                onLibrary: { pickerSource = .photoLibrary; showPicker = true })
        }
        .sheet(isPresented: $showPicker) { ImagePicker(imageData: $photo, sourceType: pickerSource) }
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func severityColor(_ s: Int) -> Color { s >= 4 ? TB.danger : (s >= 3 ? TB.attention : TB.ok) }
    private func delete(_ m: PhotoMarkup) { room.markups.removeAll { $0.id == m.id }; save() }
    private func save() { store.update(room) }
}

// MARK: - #14 Defect & Fit Note

struct DefectNoteView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    @State private var photo: Data?
    @State private var kind: DefectKind = .gap
    @State private var severity = 3
    @State private var fix = ""
    @State private var showSourceSheet = false
    @State private var showPicker = false
    @State private var pickerSource: UIImagePickerController.SourceType = .photoLibrary

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Defect & Fit Note", subtitle: "Log gaps, bad miters and lifting trim")

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            PhotoThumb(data: photo, size: 84)
                            TBButton(title: photo == nil ? "Add Photo" : "Replace", icon: "camera.fill", kind: .secondary) {
                                showSourceSheet = true
                            }
                        }
                        FieldLabel(text: "Issue Type")
                        WrapSelector(items: DefectKind.allCases, selection: $kind, label: { $0.label })
                        FieldLabel(text: "Severity")
                        TBStepper(title: "Severity (1–5)", value: $severity, range: 1...5)
                        FieldLabel(text: "Fix Action")
                        TBTextField(placeholder: "e.g. Re-cut miter at 44°", text: $fix)

                        TBButton(title: "Pin Issue", icon: "exclamationmark.triangle.fill", kind: .danger) {
                            let d = DefectNote(kind: kind, severity: severity, fixAction: fix, caption: "", photo: photo)
                            room.defects.append(d)
                            if severity >= 4 { room.status = .defect }
                            save(); fix = ""; photo = nil; severity = 3
                            toast = "Issue logged"
                        }
                    }
                }

                if !room.defects.isEmpty {
                    SectionTitle(text: "Logged defects", icon: "exclamationmark.triangle.fill")
                    ForEach(room.defects) { d in
                        TBCard(padding: 12) {
                            HStack(spacing: 12) {
                                PhotoThumb(data: d.photo, size: 56)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(d.kind.label).font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                    if !d.fixAction.isEmpty {
                                        Text(d.fixAction).font(.system(size: 12)).foregroundColor(TB.onCardSub).lineLimit(2)
                                    }
                                    StatusBadge(text: "Severity \(d.severity)", color: d.severity >= 4 ? TB.danger : TB.attention)
                                }
                                Spacer()
                                Button { delete(d) } label: { Image(systemName: "trash").foregroundColor(TB.danger) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    TBButton(title: "Keep Note", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                    TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                        fix = ""; photo = nil; kind = .gap; severity = 3; toast = "Cleared"
                    }
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Defect Note").navigationBarTitleDisplayMode(.inline)
        .actionSheet(isPresented: $showSourceSheet) {
            PhotoSourceSheet.actionSheet(
                onCamera: { pickerSource = .camera; showPicker = true },
                onLibrary: { pickerSource = .photoLibrary; showPicker = true })
        }
        .sheet(isPresented: $showPicker) { ImagePicker(imageData: $photo, sourceType: pickerSource) }
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func delete(_ d: DefectNote) { room.defects.removeAll { $0.id == d.id }; save() }
    private func save() { store.update(room) }
}

// MARK: - #12 Layout Board

struct LayoutBoardView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    private let canvasSizes = ["A4", "A3", "Square", "Wide"]
    private let items = ["Skirting", "Casing", "Joint", "Return", "Cap"]
    @State private var item = "Skirting"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Layout Board", subtitle: "See the whole trim run in one plan")

                TBCard {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(TB.cardAlt)
                        LayoutCanvas(room: room).padding(12)
                        if !room.layoutPrefs.placed {
                            VStack { Spacer()
                                Text("Tap “Place Items” to lay out the run")
                                    .font(.system(size: 11, weight: .bold)).foregroundColor(TB.onCardMuted).padding(.bottom, 8)
                            }
                        }
                    }
                    .frame(height: 240)
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Canvas Size")
                        ChipPicker(items: canvasSizes.map { IDString($0) },
                                   selection: Binding(get: { IDString(room.layoutPrefs.canvasSize) },
                                                      set: { room.layoutPrefs.canvasSize = $0.value }), label: { $0.value })
                        FieldLabel(text: "Item")
                        ChipPicker(items: items.map { IDString($0) },
                                   selection: Binding(get: { IDString(item) }, set: { item = $0.value }), label: { $0.value })
                        Toggle(isOn: $room.layoutPrefs.snap) {
                            Text("Snap to corners").font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
                        }.toggleStyle(SwitchToggleStyle(tint: TB.primary))
                        FieldLabel(text: "Notes")
                        TBTextField(placeholder: "Layout note", text: $room.layoutPrefs.notes)
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: room.layoutPrefs.placed ? "Items Placed" : "Place Items",
                             icon: room.layoutPrefs.placed ? "checkmark.circle.fill" : "square.grid.3x3.fill") {
                        withAnimation(.spring()) { room.layoutPrefs.placed = true }
                        save(); toast = "\(item) placed on plan"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Layout", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.layoutPrefs = LayoutPrefs(); item = "Skirting"; toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: RoomDetailView(roomID: roomID)) {
                        NavRow(title: "Open Room Detail", subtitle: "Back to the room card", icon: "house.fill")
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Layout Board").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func save() { store.update(room) }
}

// MARK: - #13 Install Sequence

struct InstallSequenceView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Install Sequence", subtitle: "Install in order, hide the last joint")

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Start Wall")
                        if room.walls.isEmpty {
                            Text("Add walls in Perimeter Capture first.").font(.system(size: 12)).foregroundColor(TB.onCardMuted)
                        } else {
                            ChipPicker(items: room.walls.map { IDString($0.label) },
                                       selection: Binding(get: { IDString(room.install.startWall.isEmpty ? (room.walls.first?.label ?? "") : room.install.startWall) },
                                                          set: { room.install.startWall = $0.value }),
                                       label: { $0.value })
                        }
                        FieldLabel(text: "Direction")
                        WrapSelector(items: ["Clockwise", "Counter-clockwise"].map { IDString($0) },
                                     selection: Binding(get: { IDString(room.install.direction) }, set: { room.install.direction = $0.value }),
                                     label: { $0.value })
                        FieldLabel(text: "Finish Point")
                        TBTextField(placeholder: "Where the last joint hides", text: $room.install.finishPoint, icon: "flag.fill")
                        FieldLabel(text: "Notes")
                        TBTextField(placeholder: "Sequence notes", text: $room.install.notes)
                    }
                }

                // Generated order preview
                TBCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitleOnCard(text: "Suggested order")
                        ForEach(Array(orderedWalls().enumerated()), id: \.offset) { idx, wall in
                            HStack(spacing: 10) {
                                ZStack {
                                    Circle().fill(TB.primaryGradient).frame(width: 26, height: 26)
                                    Text("\(idx + 1)").font(.system(size: 12, weight: .black)).foregroundColor(TB.onPrimary)
                                }
                                Text("Wall \(wall.label) — \(tbNum(wall.length))\(room.unitSymbol)")
                                    .font(.system(size: 13, weight: .semibold)).foregroundColor(TB.onCard)
                                Spacer()
                                if idx == orderedWalls().count - 1 {
                                    StatusBadge(text: "hide joint", color: TB.attention, icon: "eye.slash.fill")
                                }
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Set Sequence", icon: "list.number") { save(); toast = "Sequence set" }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Sequence", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.install = InstallPlan(); toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: DefectNoteView(roomID: roomID)) {
                        NavRow(title: "Open Defect Note", subtitle: "Log a fit issue", icon: "exclamationmark.triangle.fill", tint: TB.danger)
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Install Sequence").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func orderedWalls() -> [Wall] {
        guard !room.walls.isEmpty else { return [] }
        let startLabel = room.install.startWall.isEmpty ? room.walls[0].label : room.install.startWall
        guard let startIdx = room.walls.firstIndex(where: { $0.label == startLabel }) else { return room.walls }
        var ordered = Array(room.walls[startIdx...]) + Array(room.walls[..<startIdx])
        if room.install.direction.hasPrefix("Counter") { ordered.reverse() }
        return ordered
    }
    private func save() { store.update(room) }
}

// MARK: - #16 Approval Signoff

struct ApprovalSignoffView: View {
    let roomID: UUID
    @EnvironmentObject var store: AppDataStore
    @State private var room = Room(title: "")
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Approval Signoff", subtitle: "Review the evidence, record a decision")

                // Evidence
                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitleOnCard(text: "Evidence")
                        HStack(spacing: 10) {
                            miniStat("\(room.markups.count)", "Markups")
                            miniStat("\(room.defects.count)", "Defects")
                            miniStat("\(room.corners.count)", "Corners")
                        }
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Reviewer")
                        TBTextField(placeholder: "Name", text: $room.signoff.reviewer, icon: "person.fill")
                        FieldLabel(text: "Decision")
                        WrapSelector(items: SignoffDecision.allCases, selection: $room.signoff.decision, label: { $0.label })
                        FieldLabel(text: "Comment")
                        TBTextField(placeholder: "Notes for the record", text: $room.signoff.comment)
                        FieldLabel(text: "Date")
                        DatePicker("", selection: $room.signoff.date, displayedComponents: .date)
                            .labelsHidden().accentColor(TB.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        FieldLabel(text: "Signature")
                        SignaturePad(signatureData: $room.signoff.signature)
                    }
                }

                if room.signoff.signed {
                    TBCard {
                        HStack {
                            Image(systemName: "checkmark.seal.fill").foregroundColor(room.signoff.decision.color)
                            Text("Signed off: \(room.signoff.decision.label) · \(tbDate(room.signoff.date))")
                                .font(.system(size: 13, weight: .bold)).foregroundColor(TB.onCard)
                        }
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Approve Room", icon: "checkmark.seal.fill", kind: room.signoff.decision == .rejected ? .danger : .primary) {
                        room.signoff.signed = true
                        room.signoff.date = Date()
                        if room.signoff.decision == .approved { room.status = .done }
                        else if room.signoff.decision == .rework { room.status = .inProgress }
                        save(); toast = "Signoff recorded"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Keep Signoff", icon: "tray.and.arrow.down.fill", kind: .secondary) { save(); toast = "Saved" }
                        TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                            room.signoff = Signoff(); toast = "Cleared"
                        }
                    }
                    NavigationLink(destination: ReportsScreen(initialProject: room.projectName)) {
                        NavRow(title: "Open Reports", subtitle: "Build a PDF report", icon: "doc.text.fill")
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Approval").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { if let r = store.room(id: roomID) { room = r } }
    }

    private func miniStat(_ v: String, _ c: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.system(size: 16, weight: .heavy)).foregroundColor(TB.primary)
            Text(c).font(.system(size: 10, weight: .semibold)).foregroundColor(TB.onCardMuted)
        }.frame(maxWidth: .infinity).padding(.vertical, 8).background(TB.cardAlt).cornerRadius(12)
    }
    private func save() { store.update(room) }
}

// Small on-card section title
struct SectionTitleOnCard: View {
    var text: String
    var body: some View {
        Text(text).font(.system(size: 12, weight: .heavy)).foregroundColor(TB.onCardSub)
            .textCase(.uppercase)
    }
}
