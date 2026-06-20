//
//  ReportsView.swift
//  TrimBuild
//
//  Reports tab: hub + Reports & Export (#18) and Reminders Center (#17).
//

import SwiftUI

// MARK: - Hub

struct ReportsHub: View {
    @EnvironmentObject var store: AppDataStore

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TBHeader("Reports", subtitle: "Analytics, export & reminders")

                    // Analytics across all rooms
                    HStack(spacing: 10) {
                        StatPill(value: "\(store.rooms.count)", caption: "Rooms", color: TB.working, icon: "square.grid.2x2.fill")
                        StatPill(value: "\(tbNum(store.totalLinearMetres))", caption: "Total run", color: TB.primary, icon: "ruler.fill")
                        StatPill(value: "\(store.roomsDone)", caption: "Done", color: TB.ok, icon: "checkmark.seal.fill")
                    }
                    HStack(spacing: 10) {
                        StatPill(value: "\(store.totalCorners)", caption: "Corners", color: TB.secondary, icon: "arrow.down.right.and.arrow.up.left")
                        StatPill(value: "\(store.totalDefects)", caption: "Defects", color: TB.danger, icon: "exclamationmark.triangle.fill")
                        StatPill(value: "\(tbNum(store.avgWaste))%", caption: "Avg offcut", color: TB.attention, icon: "scissors")
                    }

                    // Readiness bars
                    if !store.rooms.isEmpty {
                        TBCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionTitleOnCard(text: "Room readiness")
                                ForEach(store.rooms) { room in
                                    HStack(spacing: 10) {
                                        Text(room.title).font(.system(size: 12, weight: .bold))
                                            .foregroundColor(TB.onCard).frame(width: 90, alignment: .leading).lineLimit(1)
                                        GeometryReader { geo in
                                            ZStack(alignment: .leading) {
                                                Capsule().fill(TB.cardAlt).frame(height: 8)
                                                Capsule().fill(room.status.color)
                                                    .frame(width: geo.size.width * readiness(room), height: 8)
                                            }
                                        }.frame(height: 8)
                                        StatusBadge(text: room.status.label, color: room.status.color)
                                    }
                                }
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        navLink("Reports & Export", "Build a report or PDF", "doc.text.fill", TB.primary,
                                ReportsScreen(initialProject: store.rooms.first?.projectName ?? "My Project"))
                        navLink("Reminders Center", "Local nudges per step", "bell.fill", TB.secondary,
                                RemindersCenterView())
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
            }
            .background(TB.bgGradient.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func readiness(_ room: Room) -> CGFloat {
        switch room.status {
        case .planned: return 0.2
        case .inProgress: return 0.6
        case .done: return 1.0
        case .defect: return 0.4
        }
    }
    private func navLink<D: View>(_ t: String, _ s: String, _ i: String, _ c: Color, _ d: D) -> some View {
        NavigationLink(destination: d) { NavRow(title: t, subtitle: s, icon: i, tint: c) }
            .buttonStyle(PressableStyle())
    }
}

// MARK: - #18 Reports & Export

struct ReportsScreen: View {
    var initialProject: String = "My Project"
    @EnvironmentObject var store: AppDataStore
    @Environment(\.presentationMode) var presentationMode

    @State private var project = ""
    @State private var incPerimeter = true
    @State private var incCorners = true
    @State private var incCutList = true
    @State private var incMaterials = true
    @State private var incCost = true
    @State private var incDefects = true
    @State private var incSignoff = true
    @State private var notes = ""
    @State private var preview: String?
    @State private var toast: String?

    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var shareItems: [Any] = []

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Reports & Export", subtitle: "Build a clean local report or PDF")

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(text: "Project")
                        TBTextField(placeholder: "Project name", text: $project, icon: "folder.fill")
                        Text("\(store.rooms.count) room(s) will be included.")
                            .font(.system(size: 11)).foregroundColor(TB.onCardMuted)
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: "Include Sections")
                        toggle("Perimeter & length", $incPerimeter)
                        toggle("Corners", $incCorners)
                        toggle("Cut list & sticks", $incCutList)
                        toggle("Materials", $incMaterials)
                        toggle("Cost estimate", $incCost)
                        toggle("Defects", $incDefects)
                        toggle("Approval signoff", $incSignoff)
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldLabel(text: "Notes")
                        TBTextField(placeholder: "Add report notes", text: $notes)
                    }
                }

                if let preview = preview {
                    TBCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitleOnCard(text: "Report preview")
                            Text(preview).font(.system(size: 12, weight: .medium)).foregroundColor(TB.onCardSub)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }.transition(.opacity)
                }

                VStack(spacing: 10) {
                    TBButton(title: "Generate Report", icon: "doc.text.fill") {
                        withAnimation(.spring()) { preview = buildPreview() }
                        toast = "Report generated"
                    }
                    HStack(spacing: 10) {
                        TBButton(title: "Export PDF", icon: "square.and.arrow.up", kind: .secondary) { exportPDF() }
                        TBButton(title: "Share", icon: "square.and.arrow.up.on.square", kind: .ghost) { shareText() }
                    }
                    TBButton(title: "Back to Rooms", icon: "chevron.left", kind: .ghost) {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Reports").navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        .toast($toast)
        .onAppear { if project.isEmpty { project = initialProject } }
    }

    private func toggle(_ title: String, _ binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
        }.toggleStyle(SwitchToggleStyle(tint: TB.primary))
    }

    private func sections() -> ReportSections {
        var s = ReportSections()
        if incPerimeter { s.insert(.perimeter) }
        if incCorners { s.insert(.corners) }
        if incCutList { s.insert(.cutList) }
        if incMaterials { s.insert(.materials) }
        if incCost { s.insert(.cost) }
        if incDefects { s.insert(.defects) }
        if incSignoff { s.insert(.signoff) }
        return s
    }

    private func buildPreview() -> String {
        guard !store.rooms.isEmpty else { return "No rooms to report yet." }
        var out = "Project: \(project)\nRooms: \(store.rooms.count)\n\n"
        for room in store.rooms {
            let net = TrimEngine.netLength(walls: room.walls, openings: room.openings)
            let layout = TrimEngine.computeLayout(for: room)
            out += "• \(room.title) — \(tbNum(net))\(room.unitSymbol), \(room.corners.count) corners, \(layout.stickCount) sticks, \(tbNum(layout.wastePercent))% waste\n"
        }
        if !notes.isEmpty { out += "\nNotes: \(notes)" }
        return out
    }

    private func exportPDF() {
        guard !store.rooms.isEmpty else { toast = "No rooms to export"; return }
        if let url = PDFExporter.makeReport(project: project, rooms: store.rooms,
                                            sections: sections(), notes: notes) {
            shareItems = [url]; showShare = true; toast = "PDF ready"
        } else { toast = "Export failed" }
    }

    private func shareText() {
        let text = preview ?? buildPreview()
        shareItems = [text]; showShare = true
    }
}

// MARK: - #17 Reminders Center

struct RemindersCenterView: View {
    @EnvironmentObject var store: AppDataStore
    @EnvironmentObject var notifications: NotificationManager
    @State private var toast: String?

    @State private var kind: ReminderKind = .buyTrim
    @State private var date = Date().addingTimeInterval(3600)
    @State private var roomTitle = ""
    @State private var repeatRule: RepeatRule = .none
    @State private var customTitle = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                TBHeader("Reminders Center", subtitle: "Local nudges for each step")

                if !notifications.authorized {
                    TBCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "bell.slash.fill").foregroundColor(TB.attention)
                                Text("Notifications are off").font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                            }
                            Text("Enable to get local reminders to buy trim, check angles and let glue set.")
                                .font(.system(size: 12)).foregroundColor(TB.onCardSub)
                            TBButton(title: "Enable Notifications", icon: "bell.fill") {
                                notifications.requestAuthorization { granted in
                                    toast = granted ? "Notifications enabled" : "Permission denied"
                                }
                            }
                        }
                    }
                }

                TBCard {
                    VStack(alignment: .leading, spacing: 12) {
                        FieldLabel(text: "Reminder Type")
                        WrapSelector(items: ReminderKind.allCases, selection: $kind, label: { $0.label })
                        if kind == .custom {
                            TBTextField(placeholder: "Custom reminder title", text: $customTitle)
                        }
                        FieldLabel(text: "When")
                        DatePicker("", selection: $date)
                            .labelsHidden().accentColor(TB.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        FieldLabel(text: "Room")
                        ChipPicker(items: ([IDString("None")] + store.rooms.map { IDString($0.title) }),
                                   selection: Binding(get: { IDString(roomTitle.isEmpty ? "None" : roomTitle) },
                                                      set: { roomTitle = $0.value == "None" ? "" : $0.value }),
                                   label: { $0.value })
                        FieldLabel(text: "Repeat")
                        WrapSelector(items: RepeatRule.allCases, selection: $repeatRule, label: { $0.label })

                        TBButton(title: "Add Reminder", icon: "plus.circle.fill") { addReminder() }
                    }
                }

                if !store.reminders.isEmpty {
                    SectionTitle(text: "Scheduled", icon: "bell.fill")
                    ForEach(store.reminders) { r in
                        TBCard(padding: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10).fill(TB.secondary.opacity(0.18)).frame(width: 42, height: 42)
                                    Image(systemName: r.kind.icon).foregroundColor(TB.secondary)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(r.displayTitle).font(.system(size: 14, weight: .bold)).foregroundColor(TB.onCard)
                                    Text("\(tbDateTime(r.date))\(r.repeatRule != .none ? " · \(r.repeatRule.label)" : "")\(r.roomTitle.isEmpty ? "" : " · \(r.roomTitle)")")
                                        .font(.system(size: 11)).foregroundColor(TB.onCardSub).lineLimit(2)
                                }
                                Spacer()
                                Toggle("", isOn: Binding(get: { r.enabled }, set: { toggle(r, $0) }))
                                    .labelsHidden().toggleStyle(SwitchToggleStyle(tint: TB.primary))
                                Button { remove(r) } label: { Image(systemName: "trash").foregroundColor(TB.danger) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    TBButton(title: "Keep Reminders", icon: "tray.and.arrow.down.fill", kind: .secondary) {
                        notifications.resyncAll(store.reminders); toast = "Reminders synced"
                    }
                    TBButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) {
                        kind = .buyTrim; date = Date().addingTimeInterval(3600); roomTitle = ""
                        repeatRule = .none; customTitle = ""; toast = "Cleared"
                    }
                    NavigationLink(destination: ReportsScreen(initialProject: store.rooms.first?.projectName ?? "My Project")) {
                        NavRow(title: "Open Reports", subtitle: "Build a PDF report", icon: "doc.text.fill")
                    }.buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).tabBarPadding()
        }
        .background(TB.bgGradient.ignoresSafeArea())
        .navigationTitle("Reminders").navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear { notifications.refreshStatus() }
    }

    private func addReminder() {
        let r = TrimReminder(kind: kind, customTitle: customTitle, date: date,
                             repeatRule: repeatRule, roomTitle: roomTitle, enabled: true)
        store.add(r)
        if notifications.authorized {
            notifications.notificationsEnabled = true
            notifications.schedule(r)
            toast = "Reminder scheduled"
        } else {
            notifications.requestAuthorization { granted in
                if granted { notifications.schedule(r); toast = "Reminder scheduled" }
                else { toast = "Saved (notifications off)" }
            }
        }
    }
    private func toggle(_ r: TrimReminder, _ on: Bool) {
        var updated = r; updated.enabled = on
        store.update(updated)
        if on { notifications.schedule(updated) } else { notifications.cancel(updated) }
    }
    private func remove(_ r: TrimReminder) {
        notifications.cancel(r); store.delete(r)
    }
}

func tbDateTime(_ d: Date) -> String {
    let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
    return f.string(from: d)
}
