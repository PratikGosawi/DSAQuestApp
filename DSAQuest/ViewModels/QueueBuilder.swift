import Foundation

/// Builds the review queue honoring the daily new-card budget (`newPerDay`).
enum QueueBuilder {
    /// Cards due now: reps>0 & due<=now (learning/review/mastered), plus up to
    /// `newPerDay` brand-new cards for today.
    static func buildReviewQueue(
        problems: [Problem],
        settings: AppSettingsModel,
        misc: MiscState,
        now: Date = .now
    ) -> [String] {
        let today = Gamification.dayNum(now)
        let dueExisting = problems
            .filter { $0.srs.reps > 0 && $0.srs.due <= now }
            .sorted { $0.srs.due < $1.srs.due }
            .map(\.id)

        // Remaining new-card budget for today.
        let usedToday = misc.newIntroDay == today ? misc.newIntroCount : 0
        let remainingNew = max(0, settings.newPerDay - usedToday)
        let newCards = problems
            .filter { $0.srs.reps == 0 }
            .prefix(remainingNew)
            .map(\.id)

        return dueExisting + Array(newCards)
    }

    /// Fading cards (rescue queue): reviewed cards whose current health has
    /// slipped below "Strong" but are not yet due.
    static func rescueQueue(problems: [Problem], now: Date = .now) -> [String] {
        problems
            .filter { $0.srs.reps > 0 }
            .map { ($0.id, $0.health(now: now)) }
            .filter { $0.1 > 0 && $0.1 < 0.85 }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
    }
}
