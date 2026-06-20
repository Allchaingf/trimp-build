//
//  OnboardingView.swift
//  TrimBuild
//
//  3-screen "perimeter-trace" onboarding. Each screen has a distinct gesture:
//  S1 tap-to-burst, S2 drag-to-trace, S3 gyro parallax. Loops stop on disappear.
//

import SwiftUI
import CoreMotion

// MARK: - Motion (gyro parallax)

final class MotionManager: ObservableObject {
    @Published var roll: Double = 0
    @Published var pitch: Double = 0
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let d = data else { return }
            self?.roll = d.attitude.roll
            self?.pitch = d.attitude.pitch
        }
    }
    func stop() { manager.stopDeviceMotionUpdates() }
}

// MARK: - Root onboarding

struct OnboardingView: View {
    @EnvironmentObject var store: AppDataStore
    @AppStorage("hasCompletedOnboarding") private var done = false
    @AppStorage("defaultTrimType") private var defTrim = TrimType.skirting.rawValue
    @AppStorage("defaultUnits") private var defUnits = Units.meters.rawValue

    @State private var page = 0

    // selections
    @State private var trimType: TrimType = .skirting
    @State private var frequency = "Often"
    @State private var startMode = "Create Now"
    @State private var shape: RoomShape = .rectangle
    @State private var wallCount = 4
    @State private var openings = 1
    @State private var units: Units = .meters
    @State private var roomTitle = "Living Room"
    @State private var priority: Priority = .medium
    @State private var photo: Data? = nil

    var body: some View {
        ZStack {
            TB.bgGradient.ignoresSafeArea()

            TabView(selection: $page) {
                OnboardTrimEntry(trimType: $trimType, frequency: $frequency, startMode: $startMode)
                    .tag(0)
                OnboardTrace(shape: $shape, wallCount: $wallCount, openings: $openings, units: $units)
                    .tag(1)
                OnboardFirstRoom(roomTitle: $roomTitle, priority: $priority, photo: $photo, startMode: $startMode)
                    .tag(2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

            VStack {
                // Top bar: dots + skip
                HStack {
                    HStack(spacing: 7) {
                        ForEach(0..<3) { i in
                            Capsule()
                                .fill(i == page ? TB.primary : TB.subtitleText.opacity(0.35))
                                .frame(width: i == page ? 22 : 8, height: 8)
                        }
                    }
                    Spacer()
                    Button("Skip") { finish(createSample: false, createEmpty: true) }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(TB.subtitleText)
                }
                .padding(.horizontal, 24).padding(.top, 16)

                Spacer()

                // Bottom controls
                HStack(spacing: 12) {
                    if page > 0 {
                        TBButton(title: "Back", icon: "chevron.left", kind: .ghost, fullWidth: false) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { page -= 1 }
                        }
                    }
                    TBButton(title: page < 2 ? nextTitle : "Create Room Record",
                             icon: page < 2 ? "chevron.right" : "checkmark.circle.fill") {
                        if page < 2 {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { page += 1 }
                        } else {
                            finishFromSelections()
                        }
                    }
                }
                .padding(.horizontal, 24).padding(.bottom, 28)
            }
        }
    }

    private var nextTitle: String {
        page == 0 ? "Enter \(trimType.short)" : "Set Perimeter"
    }

    private func finishFromSelections() {
        switch startMode {
        case "Use Sample": finish(createSample: true, createEmpty: false)
        case "Start Empty": finish(createSample: false, createEmpty: true)
        default:           finish(createSample: false, createEmpty: false)
        }
    }

    private func finish(createSample: Bool, createEmpty: Bool) {
        defTrim = trimType.rawValue
        defUnits = units.rawValue

        if createSample {
            store.add(SampleData.sampleRoom())
        } else if createEmpty {
            var r = SampleData.emptyRoom(title: roomTitle, trim: trimType, units: units,
                                         shape: shape, wallCount: wallCount)
            r.priority = priority
            store.add(r)
        } else {
            var r = SampleData.emptyRoom(title: roomTitle, trim: trimType, units: units,
                                         shape: shape, wallCount: wallCount)
            r.priority = priority
            r.coverImage = photo
            r.openings = (0..<openings).map { Opening(label: "Opening \($0 + 1)", width: 0.9, kind: .door) }
            store.add(r)
        }
        withAnimation(.easeInOut(duration: 0.4)) { done = true }
    }
}

// MARK: - Screen 1: tap-to-burst

private struct TrimLineIllustration: View {
    var linePos: CGFloat
    var burst: Bool
    var trimType: TrimType

    private func dx(_ i: Int) -> CGFloat { CGFloat(cos(Double(i) / 10.0 * 2.0 * Double.pi)) * 70 }
    private func dy(_ i: Int) -> CGFloat { CGFloat(sin(Double(i) / 10.0 * 2.0 * Double.pi)) * 50 }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20).fill(TB.bgSoft)
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(TB.divider, lineWidth: 1))
            GeometryReader { geo in
                Rectangle().fill(TB.trimLine.opacity(0.10))
                Rectangle().fill(TB.trimLine)
                    .frame(height: 6)
                    .shadow(color: TB.trimLine.opacity(0.7), radius: 6)
                    .position(x: geo.size.width / 2, y: geo.size.height * linePos)
                ForEach(0..<10) { i in
                    Circle().fill(i % 2 == 0 ? TB.primary : TB.secondary)
                        .frame(width: 8, height: 8)
                        .offset(x: burst ? dx(i) : 0, y: burst ? dy(i) : 0)
                        .opacity(burst ? 0 : 1)
                        .position(x: geo.size.width / 2, y: geo.size.height * linePos)
                }
            }
            VStack {
                Spacer()
                Text("Tap to place the \(trimType.short.lowercased()) line")
                    .font(.system(size: 11, weight: .bold)).foregroundColor(TB.onCardMuted)
                    .padding(.bottom, 8)
            }
        }
    }
}

private struct OnboardTrimEntry: View {
    @Binding var trimType: TrimType
    @Binding var frequency: String
    @Binding var startMode: String

    @State private var burst = false
    @State private var linePos: CGFloat = 0.8     // 0 ceiling ... 1 floor

    private let freqs = ["Rare", "Often", "Daily Pro"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Spacer().frame(height: 56)
                Text("Trim Run Entry").font(.system(size: 26, weight: .heavy)).foregroundColor(.white)
                Text("Turn a room outline into a clean trim plan. No sign-up.")
                    .font(.system(size: 14)).foregroundColor(TB.subtitleText)

                // Interactive illustration — TAP to move the trim line + burst
                TrimLineIllustration(linePos: linePos, burst: burst, trimType: trimType)
                    .frame(height: 190)
                    .contentShape(Rectangle())
                    .onTapGesture { triggerBurst() }

                VStack(alignment: .leading, spacing: 14) {
                    FieldLabel(text: "Trim Type")
                    ChipPicker(items: TrimType.allCases, selection: $trimType,
                               label: { $0.title }, icon: { $0.icon })
                        .onChange(of: trimType) { _ in moveLine() }

                    FieldLabel(text: "Use Frequency")
                    ChipPicker(items: freqs.map { IDString($0) }, selection: Binding(
                        get: { IDString(frequency) }, set: { frequency = $0.value }),
                        label: { $0.value })

                    FieldLabel(text: "Start Mode")
                    ChipPicker(items: ["Create Now", "Use Sample", "Start Empty"].map { IDString($0) },
                               selection: Binding(get: { IDString(startMode) }, set: { startMode = $0.value }),
                               label: { $0.value })
                }

                Spacer().frame(height: 120)
            }
            .padding(.horizontal, 24)
        }
        .onAppear { moveLine() }
    }

    private func moveLine() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            switch trimType {
            case .skirting:   linePos = 0.85
            case .cornice:    linePos = 0.15
            case .doorCasing: linePos = 0.5
            }
        }
    }
    private func triggerBurst() {
        burst = false
        withAnimation(.easeOut(duration: 0.6)) { burst = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { burst = false }
        moveLine()
    }
}

// MARK: - Screen 2: drag-to-trace

private struct OnboardTrace: View {
    @Binding var shape: RoomShape
    @Binding var wallCount: Int
    @Binding var openings: Int
    @Binding var units: Units

    @State private var progress: CGFloat = 0
    @State private var pulse: CGFloat = 0
    @State private var traced = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Spacer().frame(height: 56)
                Text("Trace the Perimeter").font(.system(size: 26, weight: .heavy)).foregroundColor(.white)
                Text("Trace the room — corners detect themselves.")
                    .font(.system(size: 14)).foregroundColor(TB.subtitleText)

                // Interactive: DRAG across to draw the perimeter
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(TB.bgSoft)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(TB.divider, lineWidth: 1))
                    PerimeterArt(shape: shape, progress: progress, cornerPulse: traced ? pulse : 0,
                                 showJoints: traced)
                        .padding(18)
                    if !traced {
                        VStack {
                            Spacer()
                            Label("Drag to trace", systemImage: "hand.draw.fill")
                                .font(.system(size: 12, weight: .bold)).foregroundColor(TB.primary)
                                .padding(.bottom, 10)
                        }
                    }
                }
                .frame(height: 230)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            let p = min(1, max(0, v.location.x / 240))
                            progress = p
                        }
                        .onEnded { _ in
                            withAnimation(.easeInOut(duration: 0.5)) { progress = 1 }
                            completeTrace()
                        }
                )

                FieldLabel(text: "Room Shape")
                ChipPicker(items: RoomShape.allCases, selection: $shape, label: { $0.label })
                    .onChange(of: shape) { newValue in
                        wallCount = newValue.defaultWallCount
                        progress = 0; traced = false
                    }

                TBCard {
                    VStack(spacing: 14) {
                        TBStepper(title: "Wall Count", value: $wallCount, range: 3...12)
                        Divider().background(TB.divider)
                        TBStepper(title: "Openings", value: $openings, range: 0...8)
                    }
                }

                FieldLabel(text: "Units")
                WrapSelector(items: Units.allCases, selection: $units, label: { $0.label })
                    .padding(.horizontal, 2)

                Spacer().frame(height: 120)
            }
            .padding(.horizontal, 24)
        }
    }

    private func completeTrace() {
        traced = true
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = 1 }
    }
}

// MARK: - Screen 3: gyro parallax

private struct OnboardFirstRoom: View {
    @Binding var roomTitle: String
    @Binding var priority: Priority
    @Binding var photo: Data?
    @Binding var startMode: String

    @StateObject private var motion = MotionManager()
    @State private var showPicker = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Spacer().frame(height: 56)
                Text("First Room Record").font(.system(size: 26, weight: .heavy)).foregroundColor(.white)
                Text("Create one room now or start empty. Tilt to preview.")
                    .font(.system(size: 14)).foregroundColor(TB.subtitleText)

                // Interactive: TILT for parallax depth
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(TB.bgSoft)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(TB.divider, lineWidth: 1))
                    PerimeterArt(shape: .lShape, progress: 1, cornerPulse: 0.8)
                        .padding(24)
                        .offset(x: CGFloat(motion.roll) * 22, y: CGFloat(motion.pitch) * 22)
                    VStack {
                        HStack {
                            StatusBadge(text: "Sample · L-room + door", color: TB.working, icon: "cube.fill")
                            Spacer()
                        }.padding(12)
                        Spacer()
                    }
                }
                .frame(height: 210)

                VStack(alignment: .leading, spacing: 14) {
                    FieldLabel(text: "Room Title")
                    TBCard(padding: 10) { TBTextField(placeholder: "Room name", text: $roomTitle, icon: "house.fill") }

                    TBButton(title: photo == nil ? "Add Photo" : "Photo Added",
                             icon: photo == nil ? "photo" : "checkmark", kind: .secondary) { showPicker = true }

                    FieldLabel(text: "Priority")
                    WrapSelector(items: Priority.allCases, selection: $priority, label: { $0.label })

                    FieldLabel(text: "Start Mode")
                    ChipPicker(items: ["Create Now", "Use Sample", "Start Empty"].map { IDString($0) },
                               selection: Binding(get: { IDString(startMode) }, set: { startMode = $0.value }),
                               label: { $0.value })
                }

                Spacer().frame(height: 120)
            }
            .padding(.horizontal, 24)
        }
        .sheet(isPresented: $showPicker) { ImagePicker(imageData: $photo, sourceType: .photoLibrary) }
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }
}

// Small Identifiable string wrapper for ChipPicker with plain strings.
struct IDString: Hashable, Identifiable {
    var value: String
    var id: String { value }
    init(_ v: String) { value = v }
}
