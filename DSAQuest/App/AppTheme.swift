import SwiftUI

/// Central palette + typography helpers. Colors mirror the web app's
/// "Atlantic Waves" (dark) and "Child of Light" (light) themes. Status colors
/// stay identical across both themes.
enum AppTheme {
    // Backgrounds
    static let darkBackground = Color(hex: 0x0B1517)
    static let lightBackground = Color(hex: 0xF4FAF7)

    // Glass / surface
    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x122225) : Color.white
    }

    // Brand gradient stops
    static let brandTeal = Color(hex: 0x3E6F6A)
    static let brandSage = Color(hex: 0x6FA08B)
    static let brandMist = Color(hex: 0xA9C8B5)

    static let brandGradient = LinearGradient(
        colors: [Color(hex: 0x3A5F64), Color(hex: 0x233E42), Color(hex: 0x0D1A1C)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let xpGradient = LinearGradient(
        colors: [brandTeal, brandSage, brandMist],
        startPoint: .leading, endPoint: .trailing
    )

    // Status colors — identical in both themes
    static let easy = Color(hex: 0x34D399)   // green
    static let medium = Color(hex: 0xFBBF24) // amber
    static let hard = Color(hex: 0xFB7185)   // rose

    static let flame = Color(hex: 0xFB923C)

    /// Memory-health tint (mirrors `healthColor` in the web app).
    static func health(_ h: Double) -> (fg: Color, label: String) {
        if h >= 0.85 { return (easy, "Strong") }
        if h >= 0.6 { return (medium, "Fading") }
        if h > 0 { return (hard, "Critical") }
        return (Color(hex: 0x475569), "Untouched")
    }

    /// Consistency tint (mirrors `consistencyColor`).
    static func consistency(_ pct: Double) -> (fg: Color, label: String) {
        if pct >= 0.8 { return (easy, "Optimal consistency") }
        if pct >= 0.5 { return (medium, "Building momentum") }
        return (hard, "Needs attention")
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}
