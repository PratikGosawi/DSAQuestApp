import Foundation
import SwiftData

/// One graded review. XP, levels, streaks and achievements are all DERIVED
/// from these entries — mirrors the web app's `reviewLog`.
@Model
final class ReviewLogEntry {
    var ts: Date
    var gradeRaw: String
    var problemId: String
    var sessionType: String?          // "review" | "boss" | "mock" | "rescue"

    // Optional gamification metadata (embedded Codable structs).
    var wager: WagerResult?
    var patternGuess: PatternGuess?
    var drill: DrillResult?
    var bonus: Int

    @Relationship var problem: Problem?

    init(
        ts: Date = .now,
        grade: Grade,
        problemId: String,
        sessionType: String? = "review",
        wager: WagerResult? = nil,
        patternGuess: PatternGuess? = nil,
        drill: DrillResult? = nil,
        bonus: Int = 0
    ) {
        self.ts = ts
        self.gradeRaw = grade.rawValue
        self.problemId = problemId
        self.sessionType = sessionType
        self.wager = wager
        self.patternGuess = patternGuess
        self.drill = drill
        self.bonus = bonus
    }

    var grade: Grade { Grade(rawValue: gradeRaw) ?? .good }

    /// XP for this entry = base grade XP ± wager stake + bonuses (matches `entryXp`).
    var xp: Int {
        var x = grade.xp
        if let w = wager { x += w.won ? w.amount : -w.amount }
        return x + bonus
    }
}

struct WagerResult: Codable, Equatable {
    var amount: Int
    var won: Bool
}

struct PatternGuess: Codable, Equatable {
    var guess: String
    var correct: Bool
}

struct DrillResult: Codable, Equatable {
    var type: String      // "parsons" | "cloze" | "spotbug"
    var score: String?    // "auto" when skipped
    var firstTry: Bool?
}
