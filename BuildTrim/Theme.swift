//
//  Theme.swift
//  BuildTrim — Eave Trim
//
//  Central design system: palette, gradients, theme manager.
//  Palette follows the spec: dark-navy dominant, board white-grey accent,
//  bright orange primary, yellow secondary, blue rafters, cyan airflow.
//

import SwiftUI
import Combine

// MARK: - Color from hex

extension Color {
    init(hex: String) {
        let raw = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: raw).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch raw.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 14, 26, 44)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

// MARK: - Palette

enum BTColor {
    // Backgrounds
    static let bg        = Color(hex: "0E1A2C")
    static let bgDeep    = Color(hex: "091322")
    static let bgSoft    = Color(hex: "14253A")

    // Cards
    static let card      = Color(hex: "FFFFFF")
    static let cardBlue  = Color(hex: "E7F0FB")
    static let cardHover = Color(hex: "DBE9F7")
    static let cardBorder = Color(hex: "C6D8ED")

    // Primary (orange)
    static let primary       = Color(hex: "F77A1C")
    static let primaryActive = Color(hex: "E0660A")
    static let primaryGlow   = Color(hex: "FF9B4E")

    // Secondary (yellow)
    static let secondary      = Color(hex: "F4C32C")
    static let secondaryGlow  = Color(hex: "FFD964")

    // Material elements
    static let board   = Color(hex: "DCE3EC") // soffit/fascia board (light grey-white)
    static let rafter  = Color(hex: "4DA3F0") // eave / rafter blue
    static let airflow = Color(hex: "67D0E2") // vents / air
    static let fixing  = Color(hex: "F77A1C") // fixings / corners

    // Status
    static let statusOK     = Color(hex: "38C172") // ventilated / ok
    static let statusWork   = Color(hex: "4DA3F0") // in progress
    static let statusWarn   = Color(hex: "F4C32C") // attention (no vents / rot)
    static let statusDefect = Color(hex: "EF4444") // defect

    // Text on cards
    static let inkPrimary   = Color(hex: "102A4A")
    static let inkSecondary = Color(hex: "44587A")
    static let inkMuted     = Color(hex: "8AA0BE")

    // Text on dark background
    static let onDark        = Color(hex: "FFFFFF")
    static let onDarkMuted   = Color(hex: "A9BCDC")

    static let danger = Color(hex: "EF4444")

    // Effects
    static let orangeGlow = Color(hex: "F77A1C").opacity(0.32)
    static let airGlow    = Color(hex: "67D0E2").opacity(0.24)
}

// MARK: - Gradients

enum BTGradient {
    static let background = LinearGradient(
        gradient: Gradient(colors: [BTColor.bgSoft, BTColor.bg, BTColor.bgDeep]),
        startPoint: .top, endPoint: .bottom)

    static let primaryButton = LinearGradient(
        gradient: Gradient(colors: [BTColor.primaryGlow, BTColor.primary]),
        startPoint: .top, endPoint: .bottom)

    static let secondaryButton = LinearGradient(
        gradient: Gradient(colors: [BTColor.secondaryGlow, BTColor.secondary]),
        startPoint: .top, endPoint: .bottom)

    static let card = LinearGradient(
        gradient: Gradient(colors: [BTColor.card, BTColor.cardBlue]),
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let airflow = LinearGradient(
        gradient: Gradient(colors: [BTColor.airflow, BTColor.rafter]),
        startPoint: .leading, endPoint: .trailing)
}

// MARK: - Theme manager (dark / light / system)

enum AppThemeMode: String, CaseIterable, Identifiable {
    case system, dark, light
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .dark:   return "Dark"
        case .light:  return "Light"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .dark:   return "moon.stars.fill"
        case .light:  return "sun.max.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark:   return .dark
        case .light:  return .light
        }
    }
}

/// App-wide state injected as an EnvironmentObject. Owns the theme,
/// the unit / currency preferences and the accent toggle so every
/// settings change is felt across the whole app immediately.
final class ThemeManager: ObservableObject {
    @AppStorage("themeMode") var themeModeRaw: String = AppThemeMode.dark.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("useImperial") var useImperial: Bool = false {
        willSet { objectWillChange.send() }
    }
    @AppStorage("currencySymbol") var currencySymbol: String = "$" {
        willSet { objectWillChange.send() }
    }
    @AppStorage("accentIsYellow") var accentIsYellow: Bool = false {
        willSet { objectWillChange.send() }
    }

    var mode: AppThemeMode {
        get { AppThemeMode(rawValue: themeModeRaw) ?? .dark }
        set { themeModeRaw = newValue.rawValue }
    }

    var colorScheme: ColorScheme? { mode.colorScheme }

    var accent: Color { accentIsYellow ? BTColor.secondary : BTColor.primary }

    var unitLength: String { useImperial ? "ft" : "m" }
    var unitArea: String { useImperial ? "ft²" : "m²" }

    func money(_ value: Double) -> String {
        String(format: "%@%.2f", currencySymbol, value)
    }
}
