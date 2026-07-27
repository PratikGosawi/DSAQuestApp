import SwiftUI

/// Lightweight, hand-rolled syntax highlighter (keywords / strings / comments /
/// numbers only). No native library exists; scope is intentionally narrow.
struct CodeView: View {
    let code: String
    let lang: Lang

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(SyntaxHighlighter.highlight(code, lang: lang))
                .font(Typography.mono(13))
                .textSelection(.enabled)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(hex: 0x0D1A1C), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

enum SyntaxHighlighter {
    // Token colors approximating an atom-one-dark palette.
    private static let kw = Color(hex: 0xC678DD)      // keywords — purple
    private static let str = Color(hex: 0x98C379)     // strings — green
    private static let com = Color(hex: 0x5C6370)     // comments — grey
    private static let num = Color(hex: 0xD19A66)     // numbers — orange
    private static let base = Color(hex: 0xABB2BF)    // default text

    private static let pythonKeywords: Set<String> = [
        "def", "return", "if", "elif", "else", "for", "while", "in", "not", "and",
        "or", "is", "None", "True", "False", "import", "from", "as", "class",
        "with", "try", "except", "finally", "lambda", "yield", "break", "continue",
        "pass", "global", "nonlocal", "raise", "assert", "del", "await", "async"
    ]
    private static let sqlKeywords: Set<String> = [
        "SELECT", "FROM", "WHERE", "JOIN", "ON", "GROUP", "BY", "ORDER", "HAVING",
        "WITH", "AS", "PARTITION", "OVER", "AND", "OR", "NOT", "IN", "DESC", "ASC",
        "INNER", "LEFT", "RIGHT", "OUTER", "DENSE_RANK", "RANK", "ROW_NUMBER",
        "COUNT", "SUM", "AVG", "MIN", "MAX", "DISTINCT", "LIMIT", "CASE", "WHEN",
        "THEN", "END", "UNION", "ALL"
    ]

    static func highlight(_ code: String, lang: Lang) -> AttributedString {
        var result = AttributedString(code)
        result.foregroundColor = base

        let ns = code as NSString
        let full = NSRange(location: 0, length: ns.length)

        func apply(_ pattern: String, _ color: Color, options: NSRegularExpression.Options = []) {
            guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return }
            re.enumerateMatches(in: code, range: full) { match, _, _ in
                guard let m = match, let r = Range(m.range, in: result) else { return }
                result[r].foregroundColor = color
            }
        }

        // Numbers first, then keywords, then strings/comments override.
        apply("\\b\\d+(\\.\\d+)?\\b", num)

        switch lang {
        case .python, .pyspark:
            let kws = pythonKeywords.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
            apply("\\b(\(kws))\\b", kw)
            apply("#.*", com)
        case .sql:
            let kws = sqlKeywords.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
            apply("\\b(\(kws))\\b", kw, options: [.caseInsensitive])
            apply("--.*", com)
        }

        // Strings last so they win over keyword coloring inside quotes.
        apply("'([^'\\\\]|\\\\.)*'", str)
        apply("\"([^\"\\\\]|\\\\.)*\"", str)

        return result
    }
}
