import SwiftUI

enum AppTheme {
    static let amber = Color(hex: "F59E0B")
    static let amberBright = Color(hex: "FBBF24")
    static let amberDeep = Color(hex: "D97706")

    static let emerald = Color(hex: "10B981")
    static let emeraldBright = Color(hex: "34D399")
    static let emeraldDeep = Color(hex: "059669")

    static let sky = Color(hex: "38BDF8")
    static let indigo = Color(hex: "818CF8")
    static let rose = Color(hex: "FB7185")

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "0B0F1A") : Color(hex: "F4F6FA")
    }

    static func cardBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "141B2D") : Color.white
    }

    static func secondaryCard(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "1C253D") : Color(hex: "EEF2F8")
    }

    static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)
    }

    static func primaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white : Color(hex: "0F172A")
    }

    static func secondaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "94A3B8") : Color(hex: "64748B")
    }

    static var fastingGradient: LinearGradient {
        LinearGradient(
            colors: [amber, amberBright, Color(hex: "FB923C")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var eatingGradient: LinearGradient {
        LinearGradient(
            colors: [emerald, emeraldBright, Color(hex: "2DD4BF")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r, g, b: UInt64
        switch clean.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (245, 158, 11)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}
