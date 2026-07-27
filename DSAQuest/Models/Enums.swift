import Foundation
import SwiftUI

enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .easy: return AppTheme.easy
        case .medium: return AppTheme.medium
        case .hard: return AppTheme.hard
        }
    }
}

enum Lang: String, Codable, CaseIterable, Identifiable {
    case python = "Python"
    case sql = "SQL"
    case pyspark = "PySpark"

    var id: String { rawValue }
}

/// SRS lifecycle state, derived from stability S and rep count.
enum SRSStateName: String, Codable {
    case new
    case learning
    case review
    case mastered
}

/// The four review grades.
enum Grade: String, Codable, CaseIterable, Identifiable {
    case fail
    case hard
    case good
    case easy

    var id: String { rawValue }

    /// Numeric grade fail=1 … easy=4 (matches GRADE_NUM).
    var num: Int {
        switch self {
        case .fail: return 1
        case .hard: return 2
        case .good: return 3
        case .easy: return 4
        }
    }

    /// Base XP value (matches XP_VAL).
    var xp: Int {
        switch self {
        case .fail: return 5
        case .hard: return 12
        case .good: return 20
        case .easy: return 30
        }
    }

    var label: String {
        switch self {
        case .fail: return "Again"
        case .hard: return "Hard"
        case .good: return "Good"
        case .easy: return "Easy"
        }
    }

    var color: Color {
        switch self {
        case .fail: return AppTheme.hard
        case .hard: return AppTheme.medium
        case .good: return AppTheme.brandSage
        case .easy: return AppTheme.easy
        }
    }
}

let PATTERNS: [String] = [
    "Sliding Window", "Two Pointers", "Fast & Slow Pointers", "Binary Search",
    "Graphs (BFS/DFS)", "Dynamic Programming", "Heap / Top-K", "Backtracking",
    "SQL Window Functions", "PySpark Patterns"
]
