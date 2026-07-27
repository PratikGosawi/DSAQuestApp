import Foundation
import SwiftData

@Model
final class Problem {
    @Attribute(.unique) var id: String
    var title: String
    var pattern: String
    var difficultyRaw: String
    var langRaw: String
    var statement: String
    var triggers: [String]
    var qaMarkdown: String            // legacy pipe-table QA ("qa" in web)
    var qaPairs: [QAPair]             // flip-card pairs
    var theory: String
    var diagramAscii: String

    /// Large blobs stored outside the main store automatically.
    @Attribute(.externalStorage) var diagramPdf: Data?
    @Attribute(.externalStorage) var diagramImg: Data?

    var code: String
    var srs: SRSState

    @Relationship(deleteRule: .cascade, inverse: \ReviewLogEntry.problem)
    var logEntries: [ReviewLogEntry] = []

    init(
        id: String = "n" + UUID().uuidString.prefix(8),
        title: String = "Untitled",
        pattern: String = PATTERNS[0],
        difficulty: Difficulty = .medium,
        lang: Lang = .python,
        statement: String = "",
        triggers: [String] = [],
        qaMarkdown: String = "",
        qaPairs: [QAPair] = [],
        theory: String = "",
        diagramAscii: String = "",
        code: String = "",
        srs: SRSState = .fresh()
    ) {
        self.id = id
        self.title = title
        self.pattern = pattern
        self.difficultyRaw = difficulty.rawValue
        self.langRaw = lang.rawValue
        self.statement = statement
        self.triggers = triggers
        self.qaMarkdown = qaMarkdown
        self.qaPairs = qaPairs
        self.theory = theory
        self.diagramAscii = diagramAscii
        self.code = code
        self.srs = srs
    }

    // Convenience typed accessors.
    var difficulty: Difficulty {
        get { Difficulty(rawValue: difficultyRaw) ?? .medium }
        set { difficultyRaw = newValue.rawValue }
    }
    var lang: Lang {
        get { Lang(rawValue: langRaw) ?? .python }
        set { langRaw = newValue.rawValue }
    }

    /// Live memory health = retrievability right now (0 for untouched cards).
    func health(now: Date = .now) -> Double {
        FSRSEngine.srsHealth(srs, now: now)
    }
}
