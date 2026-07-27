import Foundation

/// XP / levels / streaks / consistency — all derived from the review log.
/// Verbatim port of the web app's arithmetic.
enum Gamification {
    static let dailyGoal = 10
    static let levelTitles = [
        "Novice", "Apprentice", "Pattern Scout", "Algorithm Adept", "Loop Slayer",
        "Heap Hero", "Graph Wizard", "DP Sorcerer", "Interview Gladiator",
        "Code Samurai", "Grandmaster", "Legend"
    ]

    // MARK: - XP & levels

    static func totalXP(_ log: [ReviewLogEntry]) -> Int {
        max(0, log.reduce(0) { $0 + $1.xp })
    }

    struct LevelInfo {
        var level: Int
        var into: Int   // XP earned into current level
        var need: Int   // XP required for current level
        var pct: Double
        var title: String
    }

    static func levelInfo(_ xp: Int) -> LevelInfo {
        var lvl = 1
        var rem = xp
        var need = 120
        while rem >= need {
            rem -= need
            lvl += 1
            need = Int((120.0 * pow(Double(lvl), 1.22)).rounded())
        }
        let title = levelTitles[min(levelTitles.count - 1, (lvl - 1) / 2)]
        return LevelInfo(level: lvl, into: rem, need: need,
                         pct: min(1, Double(rem) / Double(need)), title: title)
    }

    // MARK: - Day helpers

    /// Integer day number (local midnight), matching the web app's `dayNum`.
    static func dayNum(_ date: Date) -> Int {
        let start = Calendar.current.startOfDay(for: date)
        return Int((start.timeIntervalSince1970 / 86_400).rounded())
    }

    // MARK: - Streaks

    struct StreakInfo { var streak: Int; var today: Bool }

    static func streak(_ log: [ReviewLogEntry]) -> StreakInfo {
        let days = Set(log.map { dayNum($0.ts) })
        let today = dayNum(.now)
        var cur = days.contains(today) ? today : today - 1 // grace: yesterday keeps it alive
        var streak = 0
        while days.contains(cur) { streak += 1; cur -= 1 }
        return StreakInfo(streak: streak, today: days.contains(today))
    }

    static func longestStreak(_ log: [ReviewLogEntry]) -> Int {
        let days = Array(Set(log.map { dayNum($0.ts) })).sorted()
        var best = 0, run = 0
        var prev: Int? = nil
        for d in days {
            run = (prev != nil && d == prev! + 1) ? run + 1 : 1
            if run > best { best = run }
            prev = d
        }
        return best
    }

    static func todayCount(_ log: [ReviewLogEntry]) -> Int {
        let k = dayNum(.now)
        return log.filter { dayNum($0.ts) == k }.count
    }

    // MARK: - Rolling consistency

    struct Consistency {
        var pct: Double
        var prevPct: Double
        var hitDays: Int
        var days: Int
        var trend: Int   // 1 up, -1 down, 0 flat
    }

    static func rollingConsistency(_ log: [ReviewLogEntry], windowDays: Int, now: Date = .now) -> Consistency {
        let today = dayNum(now)
        let daySet = Set(log.map { dayNum($0.ts) })
        func pctFor(_ endDay: Int) -> Double {
            var hit = 0
            for i in 0..<windowDays where daySet.contains(endDay - i) { hit += 1 }
            return Double(hit) / Double(windowDays)
        }
        let pct = pctFor(today)
        let prev = pctFor(today - 1)
        return Consistency(
            pct: pct, prevPct: prev,
            hitDays: Int((pct * Double(windowDays)).rounded()),
            days: windowDays,
            trend: pct > prev ? 1 : (pct < prev ? -1 : 0)
        )
    }
}
