import Foundation
import SwiftData

enum SoundMode: String, Codable, CaseIterable {
    case off, lastMinute, everySecond
}

enum ThemePreference: String, Codable, CaseIterable {
    case system, dark, light
}

/// Singleton settings row. Mirrors DEFAULT_SETTINGS in the web app.
@Model
final class AppSettingsModel {
    var soundRaw: String
    var desiredRetention: Double   // FSRS target recall
    var newPerDay: Int
    var patternQuiz: Bool
    var dailyGoal: Int
    var consistencyWindow: Int     // rolling window days
    var themeRaw: String

    init(
        sound: SoundMode = .lastMinute,
        desiredRetention: Double = 0.9,
        newPerDay: Int = 5,
        patternQuiz: Bool = true,
        dailyGoal: Int = 10,
        consistencyWindow: Int = 7,
        theme: ThemePreference = .system
    ) {
        self.soundRaw = sound.rawValue
        self.desiredRetention = desiredRetention
        self.newPerDay = newPerDay
        self.patternQuiz = patternQuiz
        self.dailyGoal = dailyGoal
        self.consistencyWindow = consistencyWindow
        self.themeRaw = theme.rawValue
    }

    var sound: SoundMode {
        get { SoundMode(rawValue: soundRaw) ?? .lastMinute }
        set { soundRaw = newValue.rawValue }
    }
    var theme: ThemePreference {
        get { ThemePreference(rawValue: themeRaw) ?? .system }
        set { themeRaw = newValue.rawValue }
    }
}

/// Misc app state: daily new-card intro budget + boss/mock history.
@Model
final class MiscState {
    var newIntroDay: Int
    var newIntroCount: Int
    var bossHistory: [BossRecord]
    var mockHistory: [MockRecord]

    init(
        newIntroDay: Int = 0,
        newIntroCount: Int = 0,
        bossHistory: [BossRecord] = [],
        mockHistory: [MockRecord] = []
    ) {
        self.newIntroDay = newIntroDay
        self.newIntroCount = newIntroCount
        self.bossHistory = bossHistory
        self.mockHistory = mockHistory
    }
}

struct BossRecord: Codable, Equatable {
    var week: Int
    var name: String
    var won: Bool
    var ts: Date
}

struct MockRecord: Codable, Equatable {
    var preset: String
    var verdict: String
    var score: Int
    var ts: Date
}
