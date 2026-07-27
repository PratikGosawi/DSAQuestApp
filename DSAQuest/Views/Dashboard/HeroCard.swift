import SwiftUI

/// Dashboard hero: level/XP, streak flame, weekly dots, and three rings
/// (goal / mastery / consistency). Phase 2 gamification surfaced here.
struct HeroCard: View {
    let problems: [Problem]
    let log: [ReviewLogEntry]
    let settings: AppSettingsModel

    private var xp: Int { Gamification.totalXP(log) }
    private var level: Gamification.LevelInfo { Gamification.levelInfo(xp) }
    private var streak: Gamification.StreakInfo { Gamification.streak(log) }
    private var todayCount: Int { Gamification.todayCount(log) }
    private var consistency: Gamification.Consistency {
        Gamification.rollingConsistency(log, windowDays: settings.consistencyWindow)
    }
    private var masteredPct: Double {
        problems.isEmpty ? 0 : Double(problems.filter { $0.srs.state == .mastered }.count) / Double(problems.count)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                levelBadge
                Spacer()
                streakFlame
            }
            rings
        }
        .padding()
        .glassCard(cornerRadius: 24)
    }

    private var levelBadge: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("\(level.level)")
                    .font(.headline).fontWeight(.black)
                    .frame(width: 28, height: 28)
                    .background(AppTheme.brandGradient, in: Circle())
                    .foregroundStyle(.white)
                Text(level.title).font(.subheadline).fontWeight(.semibold)
            }
            ProgressView(value: level.pct)
                .tint(AppTheme.brandSage)
                .frame(width: 140)
            Text("\(level.into)/\(level.need) XP · \(xp.formatted()) total")
                .font(.caption2).foregroundStyle(.tertiary)
        }
    }

    private var streakFlame: some View {
        VStack(spacing: 2) {
            Image(systemName: "flame.fill")
                .font(.system(size: 34))
                .foregroundStyle(streak.streak > 0 ? AppTheme.flame : Color.secondary.opacity(0.4))
                .symbolEffect(.pulse, options: .repeating, isActive: streak.streak > 0)
            Text("\(streak.streak)")
                .font(Typography.display(20, weight: .black))
                .contentTransition(.numericText())
            Text(streak.today ? "day streak" : "keep it alive!")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }

    private var rings: some View {
        HStack(spacing: 20) {
            ring(value: min(1, Double(todayCount) / Double(max(1, settings.dailyGoal))),
                 color: AppTheme.brandSage, symbol: "target",
                 label: "Goal", detail: "\(todayCount)/\(settings.dailyGoal)")
            ring(value: masteredPct, color: AppTheme.easy, symbol: "checkmark.seal.fill",
                 label: "Mastery", detail: "\(Int(masteredPct * 100))%")
            ring(value: consistency.pct, color: AppTheme.consistency(consistency.pct).fg,
                 symbol: "waveform.path.ecg", label: "Consistency",
                 detail: "\(Int(consistency.pct * 100))%")
        }
    }

    private func ring(value: Double, color: Color, symbol: String, label: String, detail: String) -> some View {
        VStack(spacing: 6) {
            RingProgressView(progress: value, lineWidth: 8, gradient: .brand(color)) {
                Image(systemName: symbol).font(.headline).foregroundStyle(color)
            }
            .frame(width: 62, height: 62)
            Text(detail).font(.caption).fontWeight(.semibold)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
