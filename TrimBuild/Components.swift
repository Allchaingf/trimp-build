//
//  Components.swift
//  TrimBuild
//
//  Reusable themed UI primitives. iOS 14 compatible (no Material, no .tint,
//  no value-based .animation).
//

import SwiftUI

// MARK: - Screen background

struct TBScreen<Content: View>: View {
    var content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        ZStack {
            TB.bgGradient.ignoresSafeArea()
            content
        }
    }
}

// MARK: - Pressable button style (scale on tap)

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7))
    }
}

// MARK: - Buttons

enum TBButtonKind { case primary, secondary, danger, ghost }

struct TBButton: View {
    var title: String
    var icon: String? = nil
    var kind: TBButtonKind = .primary
    var fullWidth: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.system(size: 15, weight: .bold)) }
                Text(title).font(.system(size: 15, weight: .bold))
            }
            .foregroundColor(fg)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(bg)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(strokeColor, lineWidth: kind == .ghost ? 1.4 : 0)
            )
            .shadow(color: glow, radius: kind == .primary ? 12 : 0, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle())
    }

    private var fg: Color {
        switch kind {
        case .primary:   return TB.onPrimary
        case .secondary: return TB.onSecondary
        case .danger:    return .white
        case .ghost:     return TB.titleText
        }
    }
    @ViewBuilder private var bg: some View {
        switch kind {
        case .primary:   TB.primaryGradient
        case .secondary: TB.secondaryGradient
        case .danger:    TB.danger
        case .ghost:     Color.clear
        }
    }
    private var strokeColor: Color { kind == .ghost ? TB.trimLine.opacity(0.6) : .clear }
    private var glow: Color {
        switch kind {
        case .primary: return TB.orangeGlow
        case .secondary: return TB.yellowGlow
        default: return .clear
        }
    }
}

// MARK: - Card

struct TBCard<Content: View>: View {
    var padding: CGFloat = 16
    var content: Content
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TB.card)
            .cornerRadius(18)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(TB.cardBorder.opacity(0.5), lineWidth: 1))
            .shadow(color: TB.shadow, radius: 10, x: 0, y: 8)
    }
}

// MARK: - Section header (over background)

struct SectionTitle: View {
    var text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(TB.primary).font(.system(size: 15, weight: .bold))
            }
            Text(text).font(.system(size: 14, weight: .heavy))
                .foregroundColor(TB.subtitleText)
                .textCase(.uppercase)
            Spacer()
        }
    }
}

// MARK: - Field label

struct FieldLabel: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(TB.onCardSub)
    }
}

// MARK: - Text field (on a card)

struct TBTextField: View {
    var placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(TB.onCardMuted).font(.system(size: 14))
            }
            TextField(placeholder, text: $text)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(TB.onCard)
                .accentColor(TB.primary)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(TB.cardAlt)
        .cornerRadius(12)
    }
}

// MARK: - Number field (Double binding)

struct NumberField: View {
    var placeholder: String
    @Binding var value: Double
    var suffix: String? = nil
    var icon: String? = nil

    @State private var text: String = ""

    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(TB.onCardMuted).font(.system(size: 14))
            }
            TextField(placeholder, text: $text)
                .keyboardType(.decimalPad)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(TB.onCard)
                .accentColor(TB.primary)
                .onAppear { text = format(value) }
                .onChange(of: text) { newValue in
                    let cleaned = newValue.replacingOccurrences(of: ",", with: ".")
                    if let d = Double(cleaned) { value = d }
                    else if cleaned.isEmpty { value = 0 }
                }
                .onChange(of: value) { newValue in
                    // keep field in sync if value is reset externally (e.g. Clear)
                    if Double(text.replacingOccurrences(of: ",", with: ".")) != newValue {
                        text = format(newValue)
                    }
                }
            if let suffix = suffix {
                Text(suffix).font(.system(size: 13, weight: .bold)).foregroundColor(TB.onCardMuted)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(TB.cardAlt)
        .cornerRadius(12)
    }

    private func format(_ d: Double) -> String {
        if d == d.rounded() { return String(Int(d)) }
        return String(format: "%.2f", d)
    }
}

// MARK: - Stepper row

struct TBStepper: View {
    var title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 0...99
    var body: some View {
        HStack {
            Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
            Spacer()
            Button { if value > range.lowerBound { value -= 1 } } label: {
                Image(systemName: "minus.circle.fill").font(.system(size: 24))
                    .foregroundColor(value > range.lowerBound ? TB.primary : TB.onCardMuted)
            }.buttonStyle(PressableStyle())
            Text("\(value)").font(.system(size: 16, weight: .heavy))
                .foregroundColor(TB.onCard).frame(minWidth: 34)
            Button { if value < range.upperBound { value += 1 } } label: {
                Image(systemName: "plus.circle.fill").font(.system(size: 24))
                    .foregroundColor(value < range.upperBound ? TB.primary : TB.onCardMuted)
            }.buttonStyle(PressableStyle())
        }
    }
}

// MARK: - Chip picker (generic single-select)

struct ChipPicker<T: Hashable & Identifiable>: View {
    var items: [T]
    @Binding var selection: T
    var label: (T) -> String
    var icon: ((T) -> String)? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(items) { item in
                    let active = item == selection
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = item }
                    } label: {
                        HStack(spacing: 6) {
                            if let icon = icon { Image(systemName: icon(item)).font(.system(size: 12, weight: .bold)) }
                            Text(label(item)).font(.system(size: 13, weight: .bold))
                        }
                        .foregroundColor(active ? TB.onPrimary : TB.onCardSub)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(active ? AnyView(TB.primaryGradient) : AnyView(TB.cardAlt))
                        .cornerRadius(20)
                        .overlay(RoundedRectangle(cornerRadius: 20)
                            .stroke(active ? Color.clear : TB.cardBorder.opacity(0.6), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.vertical, 2)
        }
    }
}

// MARK: - Segmented (wrapping) selector for enums, on a card

struct WrapSelector<T: Hashable & Identifiable>: View {
    var items: [T]
    @Binding var selection: T
    var label: (T) -> String

    private let cols = [GridItem(.adaptive(minimum: 90), spacing: 8)]
    var body: some View {
        LazyVGrid(columns: cols, spacing: 8) {
            ForEach(items) { item in
                let active = item == selection
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { selection = item }
                } label: {
                    Text(label(item))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(active ? TB.onPrimary : TB.onCardSub)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(active ? AnyView(TB.primaryGradient) : AnyView(TB.cardAlt))
                        .cornerRadius(12)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

// MARK: - Stat pill

struct StatPill: View {
    var value: String
    var caption: String
    var color: Color = TB.primary
    var icon: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 16, weight: .bold)).foregroundColor(color)
            }
            Text(value).font(.system(size: 20, weight: .heavy)).foregroundColor(TB.onCard)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(caption).font(.system(size: 11, weight: .semibold)).foregroundColor(TB.onCardMuted)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(TB.card)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(color.opacity(0.35), lineWidth: 1.2))
    }
}

// MARK: - Badge

struct StatusBadge: View {
    var text: String
    var color: Color
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 5) {
            if let icon = icon { Image(systemName: icon).font(.system(size: 10, weight: .bold)) }
            Text(text).font(.system(size: 11, weight: .bold))
        }
        .foregroundColor(color)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(color.opacity(0.16))
        .cornerRadius(8)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    var icon: String
    var title: String
    var message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 40, weight: .regular))
                .foregroundColor(TB.trimLine.opacity(0.7))
            Text(title).font(.system(size: 17, weight: .heavy)).foregroundColor(TB.titleText)
            Text(message).font(.system(size: 13)).foregroundColor(TB.subtitleText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40).padding(.horizontal, 24)
    }
}

// MARK: - Toast

struct ToastView: View {
    var message: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(TB.ok)
            Text(message).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Color(hex: 0x14253A))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(TB.ok.opacity(0.5), lineWidth: 1))
        .shadow(color: TB.shadow, radius: 12, y: 6)
    }
}

struct ToastModifier: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        ZStack {
            content
            if let message = message {
                VStack {
                    Spacer()
                    ToastView(message: message)
                        .padding(.bottom, 30)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation(.spring()) { self.message = nil }
                    }
                }
            }
        }
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}

// MARK: - Nav row (link-style card)

struct NavRow: View {
    var title: String
    var subtitle: String
    var icon: String
    var tint: Color = TB.primary
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.16)).frame(width: 44, height: 44)
                Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(tint)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(TB.onCard)
                Text(subtitle).font(.system(size: 12)).foregroundColor(TB.onCardMuted).lineLimit(2)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(TB.onCardMuted)
        }
        .padding(14)
        .background(TB.card)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(TB.cardBorder.opacity(0.5), lineWidth: 1))
        .shadow(color: TB.shadow, radius: 8, y: 5)
    }
}

// MARK: - Screen header (in-content, themed)

struct TBHeader<Trailing: View>: View {
    var title: String
    var subtitle: String
    var trailing: Trailing
    init(_ title: String, subtitle: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title; self.subtitle = subtitle; self.trailing = trailing()
    }
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 26, weight: .heavy)).foregroundColor(TB.titleText)
                Text(subtitle).font(.system(size: 13)).foregroundColor(TB.subtitleText)
            }
            Spacer()
            trailing
        }
    }
}

extension TBHeader where Trailing == EmptyView {
    init(_ title: String, subtitle: String) {
        self.init(title, subtitle: subtitle) { EmptyView() }
    }
}

// MARK: - Circle icon button (toolbar-style)

struct CircleIconButton: View {
    var icon: String
    var tint: Color = TB.primary
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(TB.card).frame(width: 42, height: 42)
                    .shadow(color: TB.shadow, radius: 6, y: 3)
                Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundColor(tint)
            }
        }.buttonStyle(PressableStyle())
    }
}

// MARK: - Result row (label / value)

struct ResultRow: View {
    var label: String
    var value: String
    var highlight: Bool = false
    var body: some View {
        HStack {
            Text(label).font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCardSub)
            Spacer()
            Text(value).font(.system(size: highlight ? 17 : 15, weight: .heavy))
                .foregroundColor(highlight ? TB.primary : TB.onCard)
        }
    }
}

// MARK: - Photo thumbnail (from Data)

struct PhotoThumb: View {
    var data: Data?
    var size: CGFloat = 64
    var body: some View {
        Group {
            if let data = data, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    TB.cardAlt
                    Image(systemName: "photo").foregroundColor(TB.onCardMuted)
                }
            }
        }
        .frame(width: size, height: size)
        .clipped()
        .cornerRadius(12)
    }
}

// MARK: - Room picker bar

struct RoomPickerBar: View {
    var rooms: [Room]
    @Binding var selection: UUID?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "Room", icon: "house.fill")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(rooms) { room in
                        let active = room.id == (selection ?? rooms.first?.id)
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = room.id }
                        } label: {
                            Text(room.title)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(active ? TB.onPrimary : TB.titleText)
                                .padding(.horizontal, 14).padding(.vertical, 9)
                                .background(active ? AnyView(TB.primaryGradient) : AnyView(TB.bgSoft))
                                .cornerRadius(20)
                                .overlay(RoundedRectangle(cornerRadius: 20)
                                    .stroke(active ? Color.clear : TB.divider, lineWidth: 1))
                        }.buttonStyle(PressableStyle())
                    }
                }
            }
        }
    }
}

// MARK: - Slider row

struct TBSlider: View {
    var title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var suffix: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
                Spacer()
                Text("\(formatted)\(suffix)").font(.system(size: 14, weight: .heavy)).foregroundColor(TB.primary)
            }
            Slider(value: $value, in: range, step: step)
                .accentColor(TB.primary)
        }
    }
    private var formatted: String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }
}
