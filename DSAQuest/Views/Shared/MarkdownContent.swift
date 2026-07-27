import SwiftUI

/// Renders lightweight markdown: paragraphs, bullet lists, and GitHub-style
/// pipe tables (used by the QA fields). Inline `**bold**` and `` `code` `` are
/// handled by SwiftUI's built-in `AttributedString(markdown:)`.
struct MarkdownContent: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                block.view
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private enum Block {
        case paragraph(String)
        case bullet(String)
        case table([[String]])

        @ViewBuilder var view: some View {
            switch self {
            case .paragraph(let s):
                Text(inline(s))
                    .font(.callout)
                    .foregroundStyle(.primary)
            case .bullet(let s):
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(.secondary)
                    Text(inline(s)).font(.callout)
                }
            case .table(let rows):
                TableBlock(rows: rows)
            }
        }

        func inline(_ s: String) -> AttributedString {
            (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
                ?? AttributedString(s)
        }
    }

    private var blocks: [Block] {
        var out: [Block] = []
        let lines = text.components(separatedBy: "\n")
        var tableRows: [[String]] = []

        func flushTable() {
            if !tableRows.isEmpty {
                // Drop the "|---|---|" separator row.
                let cleaned = tableRows.filter { row in
                    !row.allSatisfy { $0.allSatisfy { c in c == "-" || c == ":" || c == " " } || $0.isEmpty }
                }
                out.append(.table(cleaned))
                tableRows = []
            }
        }

        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("|") {
                let cells = line.split(separator: "|", omittingEmptySubsequences: false)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                tableRows.append(cells)
                continue
            }
            flushTable()
            if line.isEmpty { continue }
            if line.hasPrefix("- ") || line.hasPrefix("* ") {
                out.append(.bullet(String(line.dropFirst(2))))
            } else if line.hasPrefix("#") {
                out.append(.paragraph(line.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)))
            } else {
                out.append(.paragraph(line))
            }
        }
        flushTable()
        return out
    }
}

private struct TableBlock: View {
    let rows: [[String]]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        Text((try? AttributedString(markdown: cell)) ?? AttributedString(cell))
                            .font(.footnote)
                            .fontWeight(idx == 0 ? .semibold : .regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                    }
                }
                .background(idx == 0 ? Color.white.opacity(0.06) : Color.clear)
                Divider().opacity(0.2)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.white.opacity(0.1)))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
