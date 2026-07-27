import SwiftUI

/// The four grade buttons pinned at the bottom during reveal.
struct GradeBar: View {
    var onGrade: (Grade) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Grade.allCases) { g in
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onGrade(g)
                } label: {
                    VStack(spacing: 2) {
                        Text(g.label).fontWeight(.bold)
                        Text("+\(g.xp) XP").font(.caption2).opacity(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(g.color.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(g.color.opacity(0.5)))
                    .foregroundStyle(g.color)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial)
    }
}
