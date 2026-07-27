import Foundation

/// FSRS memory state embedded on every `Problem`. Codable struct so SwiftData
/// stores it as a native composite attribute. Mirrors the web app's `srs` object.
struct SRSState: Codable, Equatable {
    var algo: String = "fsrs"
    var D: Double = 5        // difficulty 1…10
    var S: Double = 0        // stability (days)
    var due: Date = .now
    var last: Date? = nil    // timestamp of last review
    var reps: Int = 0
    var lapses: Int = 0
    var lastGrade: Grade? = nil
    var interval: Int = 0    // days
    var state: SRSStateName = .new

    static func fresh() -> SRSState { SRSState() }
}

/// A Q&A flashcard pair.
struct QAPair: Codable, Equatable, Identifiable {
    var id: UUID = UUID()
    var q: String
    var a: String
}
