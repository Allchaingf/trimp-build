//
//  Theme.swift
//  TrimBuild
//
//  Design system: palette, adaptive colors, theme manager.
//

import SwiftUI

// MARK: - Color helpers

extension UIColor {
    convenience init(hex: UInt, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(UIColor(hex: hex, alpha: CGFloat(alpha)))
    }
}

/// Returns a Color that automatically adapts to dark / light interface style.
/// Works on iOS 13+ via UIColor's dynamic provider, so it re-renders instantly
/// when `preferredColorScheme` changes anywhere up the tree.
private func adaptive(dark: UInt, light: UInt) -> Color {
    Color(UIColor { trait in
        trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
    })
}

// MARK: - Brand palette (constant accents + adaptive surfaces)

enum TB {
    // Adaptive page surfaces
    static let bg          = adaptive(dark: 0x0E1A2C, light: 0xEAF1FA)
    static let bgDeep      = adaptive(dark: 0x091322, light: 0xDBE7F5)
    static let bgSoft      = adaptive(dark: 0x14253A, light: 0xF3F8FF)

    // Cards stay light-on-navy in dark mode (per spec) and pure white in light mode
    static let card        = adaptive(dark: 0xFFFFFF, light: 0xFFFFFF)
    static let cardAlt      = adaptive(dark: 0xE7F0FB, light: 0xEEF4FC)
    static let cardHover     = adaptive(dark: 0xDBE9F7, light: 0xE2ECF9)
    static let cardBorder     = Color(hex: 0xC6D8ED)
    static let divider      = Color(hex: 0x78AAFF, alpha: 0.12)

    // Text on the page background (over navy / light)
    static let titleText   = adaptive(dark: 0xFFFFFF, light: 0x102A4A)
    static let subtitleText = adaptive(dark: 0xB8CBE6, light: 0x44587A)

    // Text on cards (always navy family — cards are light in both modes)
    static let onCard      = Color(hex: 0x102A4A)
    static let onCardSub   = Color(hex: 0x44587A)
    static let onCardMuted = Color(hex: 0x8AA0BE)

    // Brand accents (constant)
    static let primary     = Color(hex: 0xF77B1C)   // orange
    static let primaryActive = Color(hex: 0xE0660A)
    static let primaryGlow  = Color(hex: 0xFF9B4E)
    static let secondary    = Color(hex: 0xF4C42D)   // yellow
    static let secondaryGlow = Color(hex: 0xFFD964)

    // Trim semantics
    static let trimLine    = Color(hex: 0x4DA3F0)   // perimeter run
    static let cornerMark  = Color(hex: 0xF77B1C)   // miters
    static let jointMark   = Color(hex: 0xF4C42D)   // joints

    // Status
    static let ok          = Color(hex: 0x38C172)
    static let working     = Color(hex: 0x4DA3F0)
    static let attention   = Color(hex: 0xF4C42D)
    static let danger      = Color(hex: 0xEF4444)

    // On-accent text
    static let onPrimary   = Color(hex: 0x0E1A2C)
    static let onSecondary = Color(hex: 0x0E1A2C)

    // Effects
    static let shadow      = Color.black.opacity(0.45)
    static let orangeGlow  = Color(hex: 0xF77B1C, alpha: 0.35)
    static let yellowGlow  = Color(hex: 0xF4C42D, alpha: 0.26)

    // Gradients
    static var bgGradient: LinearGradient {
        LinearGradient(colors: [bgDeep, bg, bgSoft],
                       startPoint: .top, endPoint: .bottom)
    }
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryGlow, primary, primaryActive],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var secondaryGradient: LinearGradient {
        LinearGradient(colors: [secondaryGlow, secondary],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Theme manager

enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.fill"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

final class ThemeManager: ObservableObject {
    @AppStorage("appTheme") private var stored: String = AppTheme.dark.rawValue {
        didSet { objectWillChange.send() }
    }

    var theme: AppTheme {
        get { AppTheme(rawValue: stored) ?? .dark }
        set { stored = newValue.rawValue }
    }

    var colorScheme: ColorScheme? { theme.colorScheme }
}
