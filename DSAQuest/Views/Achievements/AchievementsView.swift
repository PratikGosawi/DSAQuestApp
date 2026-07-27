import SwiftUI
import SwiftData

/// 22-badge grid; locked badges are greyed out with a lock overlay.
struct AchievementsView: View {
    @Query private var problems: [Problem]
    @Query private var logEntries: [ReviewLogEntry]
    @Query private var miscList: [MiscState]

    private var stats: AchStats {
        let misc = miscList.first
        return AchievementEngine.buildStats(
            problems: problems,
            log: logEntries,
            bossHistory: misc?.bossHistory ?? [],
            mockHistory: misc?.mockHistory ?? []
        )
    }

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                let unlocked = AchievementEngine.unlockedIDs(stats)
                VStack(spacing: 14) {
                    Text("\(unlocked.count) / \(AchievementEngine.catalog.count) unlocked")
                        .font(.subheadline).foregroundStyle(.secondary)
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(AchievementEngine.catalog) { ach in
                            BadgeView(achievement: ach, unlocked: unlocked.contains(ach.id))
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Achievements")
        }
    }
}

private struct BadgeView: View {
    let achievement: Achievement
    let unlocked: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color(hex: achievement.tone).opacity(unlocked ? 0.22 : 0.08))
                    .frame(width: 56, height: 56)
                Image(systemName: unlocked ? achievement.sfSymbol : "lock.fill")
                    .font(.title2)
                    .foregroundStyle(unlocked ? Color(hex: achievement.tone) : .secondary)
            }
            Text(achievement.name)
                .font(.caption).fontWeight(.semibold)
                .multilineTextAlignment(.center)
            Text(achievement.desc)
                .font(.caption2).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .glassCard(cornerRadius: 16)
        .grayscale(unlocked ? 0 : 1)
        .opacity(unlocked ? 1 : 0.65)
    }
}
