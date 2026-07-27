import Foundation
import SwiftData
import Observation

enum SessionMode: String { case review, boss, mock, rescue }

/// Card reveal tabs.
enum ArenaTab: String, CaseIterable, Identifiable {
    case flashcards = "Cards"
    case qa = "Q&A"
    case theory = "Theory"
    case diagram = "Diagram"
    case code = "Code"
    var id: String { rawValue }
    var sfSymbol: String {
        switch self {
        case .flashcards: return "rectangle.on.rectangle.angled"
        case .qa: return "bubble.left.and.bubble.right.fill"
        case .theory: return "text.book.closed.fill"
        case .diagram: return "square.grid.3x3.topleft.filled"
        case .code: return "chevron.left.forwardslash.chevron.right"
        }
    }
}

/// The review-session state machine (Phase 1 subset: statement → reveal → grade).
/// Drills / roulette / wagers are layered on in Phase 3.
enum CardPhase: Equatable {
    case statement
    case revealed(ArenaTab)
    case graded
}

@Observable
final class ArenaSessionViewModel: Identifiable {
    let id = UUID()
    let mode: SessionMode
    var queue: [String]
    var currentIndex: Int = 0
    var phase: CardPhase = .statement

    /// Wall-clock end timestamp — survives backgrounding for free.
    var deadline: Date
    var log: [ReviewLogEntry] = []
    var gradedCount = 0
    var finished = false

    private let context: ModelContext
    private let settings: AppSettingsModel
    private var problemsById: [String: Problem]

    init(mode: SessionMode, queue: [String], problems: [Problem], settings: AppSettingsModel, context: ModelContext) {
        self.mode = mode
        self.queue = queue
        self.settings = settings
        self.context = context
        self.problemsById = Dictionary(uniqueKeysWithValues: problems.map { ($0.id, $0) })
        let perCard = mode == .boss ? FSRSConstants.bossPerCard : FSRSConstants.sessionPerCard
        self.deadline = Date().addingTimeInterval(perCard)
        if queue.isEmpty { finished = true }
    }

    var currentProblem: Problem? {
        guard currentIndex < queue.count else { return nil }
        return problemsById[queue[currentIndex]]
    }

    var progressText: String {
        "\(min(currentIndex + 1, queue.count)) / \(queue.count)"
    }

    var remaining: TimeInterval { max(0, deadline.timeIntervalSinceNow) }

    // MARK: - Actions

    func reveal() {
        phase = .revealed(.flashcards)
    }

    func selectTab(_ tab: ArenaTab) {
        phase = .revealed(tab)
    }

    /// Grade the current card, persist FSRS + a log entry, then advance.
    func grade(_ grade: Grade) {
        guard let problem = currentProblem else { return }

        let newSrs = FSRSEngine.grade(problem.srs, grade, retention: settings.desiredRetention)
        problem.srs = newSrs

        let entry = ReviewLogEntry(
            grade: grade,
            problemId: problem.id,
            sessionType: mode.rawValue
        )
        entry.problem = problem
        context.insert(entry)
        problem.logEntries.append(entry)
        log.append(entry)
        gradedCount += 1

        try? context.save()

        // Fail -> requeue this card at the end (10-min relearn step).
        if grade == .fail {
            queue.append(problem.id)
        }
        advance()
    }

    private func advance() {
        currentIndex += 1
        if currentIndex >= queue.count {
            finished = true
            phase = .graded
        } else {
            phase = .statement
            let perCard = mode == .boss ? FSRSConstants.bossPerCard : FSRSConstants.sessionPerCard
            deadline = Date().addingTimeInterval(perCard)
        }
    }

    // MARK: - Summary

    var earnedXP: Int { log.reduce(0) { $0 + $1.xp } }
    var accuracy: Int {
        guard !log.isEmpty else { return 0 }
        let hits = log.filter { $0.grade != .fail }.count
        return Int((Double(hits) / Double(log.count) * 100).rounded())
    }
}
