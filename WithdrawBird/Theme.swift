//
//  Theme.swift
//  WithdrawBird
//
//  Design system: beige/amber light theme + muted dark variant.
//  All colors flow through AppTheme so the Settings theme picker
//  changes the entire app immediately.
//

import SwiftUI

// MARK: - Color(hex:)

extension Color {
    init(hex: String) {
        let raw = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: raw).scanHexInt64(&value)
        let r, g, b, a: Double
        switch raw.count {
        case 8: // RRGGBBAA
            r = Double((value & 0xFF00_0000) >> 24) / 255
            g = Double((value & 0x00FF_0000) >> 16) / 255
            b = Double((value & 0x0000_FF00) >> 8) / 255
            a = Double(value & 0x0000_00FF) / 255
        default: // RRGGBB
            r = Double((value & 0xFF0000) >> 16) / 255
            g = Double((value & 0x00FF00) >> 8) / 255
            b = Double(value & 0x0000FF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

// MARK: - Theme tokens

/// A complete palette. Two concrete instances: `.light` (spec dominant)
/// and `.dark` (muted variant) so the theme toggle is visibly different.
struct Palette {
    let bg: Color            // primary background
    let bgSecondary: Color   // secondary surface
    let bgDeep: Color        // depth / wells
    let card: Color
    let cardHover: Color
    let border: Color
    let divider: Color

    let amber: Color         // primary
    let amberActive: Color
    let amberHi: Color

    let block: Color         // red — on withdrawal / cannot sell
    let blockHi: Color
    let clear: Color         // green — clean / cleared
    let clearHi: Color
    let attention: Color     // vaccine soon

    let textPrimary: Color
    let textSecondary: Color
    let textMuted: Color

    let onPrimary: Color     // text on amber button
    let onSecondary: Color   // text on secondary button

    static let light = Palette(
        bg: Color(hex: "#FBF6EC"),
        bgSecondary: Color(hex: "#F4EAD6"),
        bgDeep: Color(hex: "#ECDFC4"),
        card: Color(hex: "#FFFFFF"),
        cardHover: Color(hex: "#FBF6EC"),
        border: Color(hex: "#E8DABE"),
        divider: Color(hex: "#EFE3C8"),
        amber: Color(hex: "#E0982A"),
        amberActive: Color(hex: "#C27D18"),
        amberHi: Color(hex: "#F4BE5A"),
        block: Color(hex: "#E5484D"),
        blockHi: Color(hex: "#F58A8D"),
        clear: Color(hex: "#4FB36B"),
        clearHi: Color(hex: "#7FD49A"),
        attention: Color(hex: "#F5B400"),
        textPrimary: Color(hex: "#3A2C12"),
        textSecondary: Color(hex: "#6E5A2C"),
        textMuted: Color(hex: "#A89464"),
        onPrimary: Color(hex: "#3A2806"),
        onSecondary: Color(hex: "#4A3514")
    )

    /// Warm, dark "lamp-lit barn" variant. Keeps amber/red/green semantics.
    static let dark = Palette(
        bg: Color(hex: "#1E1A12"),
        bgSecondary: Color(hex: "#2A2417"),
        bgDeep: Color(hex: "#15120C"),
        card: Color(hex: "#2E2818"),
        cardHover: Color(hex: "#352E1C"),
        border: Color(hex: "#463C25"),
        divider: Color(hex: "#3A3220"),
        amber: Color(hex: "#E7A741"),
        amberActive: Color(hex: "#F4BE5A"),
        amberHi: Color(hex: "#F4BE5A"),
        block: Color(hex: "#F0606A"),
        blockHi: Color(hex: "#F58A8D"),
        clear: Color(hex: "#62C982"),
        clearHi: Color(hex: "#7FD49A"),
        attention: Color(hex: "#F5C542"),
        textPrimary: Color(hex: "#F5ECDA"),
        textSecondary: Color(hex: "#C9B488"),
        textMuted: Color(hex: "#8E7C53"),
        onPrimary: Color(hex: "#241803"),
        onSecondary: Color(hex: "#F5ECDA")
    )

    // Shared glow / shadow colors
    let amberGlow = Color(hex: "#E0982A").opacity(0.22)
    let blockGlow = Color(hex: "#E5484D").opacity(0.24)
    let clearGlow = Color(hex: "#4FB36B").opacity(0.20)
    let softShadow = Color(hex: "#785A1E").opacity(0.10)

    var bgGradient: LinearGradient {
        LinearGradient(colors: [bg, bgSecondary], startPoint: .top, endPoint: .bottom)
    }
    var amberGradient: LinearGradient {
        LinearGradient(colors: [amberHi, amber], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - AppTheme selection

enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    /// nil = follow system
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Resolving palette from environment

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = .light
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension View {
    /// Injects the correct palette based on the resolved color scheme.
    func paletteFor(_ scheme: ColorScheme) -> some View {
        environment(\.palette, scheme == .dark ? .dark : .light)
    }
}

// MARK: - Typography helpers (iOS 14 safe — no .tracking/.kerning)

enum AppFont {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static func title(_ size: CGFloat = 24) -> Font { rounded(size, .bold) }
    static func heavy(_ size: CGFloat = 34) -> Font { rounded(size, .heavy) }
}
