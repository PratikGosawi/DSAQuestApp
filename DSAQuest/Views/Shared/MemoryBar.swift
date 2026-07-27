import SwiftUI

/// A thin memory-health bar (retrievability 0…1) with a tinted fill + label.
struct MemoryBar: View {
    let health: Double
    var showLabel: Bool = true

    var body: some View {
        let tint = AppTheme.health(health)
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(tint.fg)
                        .frame(width: max(4, geo.size.width * min(1, max(0, health))))
                }
            }
            .frame(height: 6)
            if showLabel {
                Text(tint.label)
                    .font(.caption2)
                    .foregroundStyle(tint.fg)
            }
        }
    }
}
