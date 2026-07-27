import Foundation

/// Stats snapshot feeding the 22 achievement predicates (mirrors `buildAchStats`).
struct AchStats {
    var total: Int
    var accuracy: Int
    var streak: Int
    var longest: Int
    var mastered: Int
    var today: Int
    var problemCount: Int
    var patternHits: Int
    var parsonsClears: Int
    var bugFinds: Int
    var wagerCount: Int
    var wagerWins: Int
    var maxWagerWin: Int
    var wagerWinRate: Double
    var rescues: Int
    var bossKills: Int
    var strongHire: Bool
}

/// One achievement definition. `sfSymbol` replaces the web's custom icon set.
struct Achievement: Identifiable {
    let id: String
    let name: String
    let desc: String
    let sfSymbol: String
    let tone: UInt          // hex color
    let test: (AchStats) -> Bool
}

enum AchievementEngine {

    static func buildStats(
        problems: [Problem],
        log: [ReviewLogEntry],
        bossHistory: [BossRecord] = [],
        mockHistory: [MockRecord] = []
    ) -> AchStats {
        let total = log.count
        let misses = log.filter { $0.grade == .fail }.count // Hard counts as recalled
        let wagers = log.compactMap { $0.wager }
        let wins = wagers.filter { $0.won }
        return AchStats(
            total: total,
            accuracy: total > 0 ? Int((Double(total - misses) / Double(total) * 100).rounded()) : 0,
            streak: Gamification.streak(log).streak,
            longest: Gamification.longestStreak(log),
            mastered: problems.filter { $0.srs.state == .mastered }.count,
            today: Gamification.todayCount(log),
            problemCount: problems.count,
            patternHits: log.filter { $0.patternGuess?.correct == true }.count,
            parsonsClears: log.filter { $0.drill?.type == "parsons" && $0.drill?.score != "auto" }.count,
            bugFinds: log.filter { $0.drill?.type == "spotbug" && $0.drill?.firstTry == true }.count,
            wagerCount: wagers.count,
            wagerWins: wins.count,
            maxWagerWin: wins.map(\.amount).max() ?? 0,
            wagerWinRate: wagers.isEmpty ? 0 : Double(wins.count) / Double(wagers.count),
            rescues: log.filter { $0.sessionType == "rescue" }.count,
            bossKills: bossHistory.filter { $0.won }.count,
            strongHire: mockHistory.contains { $0.verdict == "Strong Hire" }
        )
    }

    /// The 22-item catalog, faithfully ported.
    static let catalog: [Achievement] = [
        Achievement(id: "first", name: "First Blood", desc: "Complete your first review", sfSymbol: "bolt.fill", tone: 0x6FA08B, test: { $0.total >= 1 }),
        Achievement(id: "r25", name: "Warming Up", desc: "25 lifetime reviews", sfSymbol: "flame.fill", tone: 0xFB923C, test: { $0.total >= 25 }),
        Achievement(id: "r100", name: "Centurion", desc: "100 lifetime reviews", sfSymbol: "medal.fill", tone: 0xFBBF24, test: { $0.total >= 100 }),
        Achievement(id: "r500", name: "Marathoner", desc: "500 lifetime reviews", sfSymbol: "crown.fill", tone: 0xF472B6, test: { $0.total >= 500 }),
        Achievement(id: "s3", name: "Kindling", desc: "3-day review streak", sfSymbol: "flame.fill", tone: 0xFB923C, test: { $0.longest >= 3 }),
        Achievement(id: "s7", name: "On Fire", desc: "7-day review streak", sfSymbol: "flame.fill", tone: 0xEF4444, test: { $0.longest >= 7 }),
        Achievement(id: "s30", name: "Unstoppable", desc: "30-day review streak", sfSymbol: "crown.fill", tone: 0x3E6F6A, test: { $0.longest >= 30 }),
        Achievement(id: "m1", name: "First Master", desc: "Master your first problem", sfSymbol: "trophy.fill", tone: 0x34D399, test: { $0.mastered >= 1 }),
        Achievement(id: "m5", name: "Pattern Lord", desc: "Master 5 problems", sfSymbol: "trophy.fill", tone: 0x34D399, test: { $0.mastered >= 5 }),
        Achievement(id: "m15", name: "Grandmaster", desc: "Master 15 problems", sfSymbol: "crown.fill", tone: 0xFBBF24, test: { $0.mastered >= 15 }),
        Achievement(id: "acc", name: "Sharpshooter", desc: "85%+ recall over 30+ reviews", sfSymbol: "target", tone: 0xF472B6, test: { $0.total >= 30 && $0.accuracy >= 85 }),
        Achievement(id: "lib", name: "Collector", desc: "Track 20+ problems", sfSymbol: "cylinder.split.1x2.fill", tone: 0x7FB3C4, test: { $0.problemCount >= 20 }),
        Achievement(id: "goal", name: "Daily Hero", desc: "Hit the daily goal of \(Gamification.dailyGoal) reviews", sfSymbol: "checkmark.circle.fill", tone: 0x34D399, test: { $0.today >= Gamification.dailyGoal }),
        Achievement(id: "boss1", name: "Boss Slayer", desc: "Defeat your first weekly boss", sfSymbol: "bolt.shield.fill", tone: 0xFB7185, test: { $0.bossKills >= 1 }),
        Achievement(id: "boss5", name: "Raid Legend", desc: "Defeat 5 weekly bosses", sfSymbol: "crown.fill", tone: 0xFB7185, test: { $0.bossKills >= 5 }),
        Achievement(id: "parsons10", name: "Puzzle Master", desc: "Clear 10 reorder puzzles", sfSymbol: "square.stack.3d.up.fill", tone: 0x7FB3C4, test: { $0.parsonsClears >= 10 }),
        Achievement(id: "bug10", name: "Bug Hunter", desc: "Spot 10 injected bugs on the first try", sfSymbol: "ladybug.fill", tone: 0xFBBF24, test: { $0.bugFinds >= 10 }),
        Achievement(id: "oracle", name: "Pattern Oracle", desc: "25 correct calls in Pattern Roulette", sfSymbol: "sparkles", tone: 0xA9C8B5, test: { $0.patternHits >= 25 }),
        Achievement(id: "roller", name: "High Roller", desc: "Win a 50 XP wager", sfSymbol: "star.fill", tone: 0xF472B6, test: { $0.maxWagerWin >= 50 }),
        Achievement(id: "calib", name: "Calibrated", desc: "10+ wagers with an 80%+ win rate", sfSymbol: "checkmark.circle.fill", tone: 0x34D399, test: { $0.wagerCount >= 10 && $0.wagerWinRate >= 0.8 }),
        Achievement(id: "hire", name: "Strong Hire", desc: "Earn a Strong Hire verdict in a mock interview", sfSymbol: "medal.fill", tone: 0x6FA08B, test: { $0.strongHire }),
        Achievement(id: "rescue20", name: "Memory Medic", desc: "Rescue 20 fading cards", sfSymbol: "flame.fill", tone: 0x7FB3C4, test: { $0.rescues >= 20 })
    ]

    static func unlockedIDs(_ stats: AchStats) -> Set<String> {
        Set(catalog.filter { $0.test(stats) }.map(\.id))
    }
}
