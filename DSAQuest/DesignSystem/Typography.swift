import SwiftUI

/// Font helpers. Uses the system font by default. To match the web app exactly,
/// bundle PlusJakartaSans-*.ttf + JetBrainsMono-*.ttf and register them via
/// Info.plist `UIAppFonts`, then swap `.system` for `.custom(...)` below.
enum Typography {
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        // .custom("JetBrains Mono", size: size) once fonts are bundled.
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        // .custom("Plus Jakarta Sans", size: size) once fonts are bundled.
        .system(size: size, weight: weight, design: .rounded)
    }
}

extension View {
    /// Frosted "glass" card surface mirroring the web `.glass` style.
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
            )
    }
}
