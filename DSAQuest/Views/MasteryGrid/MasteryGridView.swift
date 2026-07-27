import SwiftUI
import SwiftData

/// Pattern × difficulty grid tinted by average memory health.
struct MasteryGridView: View {
    @Query private var problems: [Problem]

    private let patterns = PATTERNS
    private let diffs: [Difficulty] = [.easy, .medium, .hard]

    var body: some View {
        NavigationStack {
            ScrollView {
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 6) {
                    GridRow {
                        Text("").frame(width: 120)
                        ForEach(diffs) { d in
                            Text(d.rawValue)
                                .font(.caption2).fontWeight(.bold)
                                .foregroundStyle(d.color)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    ForEach(patterns, id: \.self) { pattern in
                        GridRow {
                            Text(pattern)
                                .font(.caption2)
                                .frame(width: 120, alignment: .leading)
                                .lineLimit(2)
                            ForEach(diffs) { d in
                                cell(pattern: pattern, difficulty: d)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Mastery Grid")
        }
    }

    private func cell(pattern: String, difficulty: Difficulty) -> some View {
        let matching = problems.filter { $0.pattern == pattern && $0.difficulty == difficulty }
        let reviewed = matching.filter { $0.srs.reps > 0 }
        let avg = reviewed.isEmpty ? 0 : reviewed.map { $0.health() }.reduce(0, +) / Double(reviewed.count)
        let tint = matching.isEmpty ? Color.white.opacity(0.04) : AppTheme.health(avg).fg.opacity(reviewed.isEmpty ? 0.12 : 0.35)
        return RoundedRectangle(cornerRadius: 8)
            .fill(tint)
            .frame(height: 40)
            .overlay(
                Text(matching.isEmpty ? "–" : "\(matching.count)")
                    .font(.caption2).fontWeight(.semibold)
                    .foregroundStyle(matching.isEmpty ? .tertiary : .primary)
            )
            .frame(maxWidth: .infinity)
    }
}
