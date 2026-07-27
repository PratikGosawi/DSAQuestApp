import Foundation
import SwiftData

/// A pattern "one-pager" reference card (Patterns tab).
@Model
final class PatternOnePager {
    @Attribute(.unique) var id: String
    var pattern: String
    var overview: String
    var whenText: String
    var template: String
    var variations: String
    var checklist: String

    init(
        id: String,
        pattern: String,
        overview: String = "",
        whenText: String = "",
        template: String = "",
        variations: String = "",
        checklist: String = ""
    ) {
        self.id = id
        self.pattern = pattern
        self.overview = overview
        self.whenText = whenText
        self.template = template
        self.variations = variations
        self.checklist = checklist
    }
}
