import SwiftUI
import SwiftData

/// Master-detail list of pattern one-pagers.
struct PatternsView: View {
    @Query(sort: \PatternOnePager.pattern) private var onePagers: [PatternOnePager]

    var body: some View {
        NavigationSplitView {
            List(onePagers) { op in
                NavigationLink(value: op.id) {
                    Label(op.pattern, systemImage: "puzzlepiece.fill")
                }
            }
            .navigationTitle("Patterns")
            .navigationDestination(for: String.self) { id in
                if let op = onePagers.first(where: { $0.id == id }) {
                    OnePagerDetail(onePager: op)
                }
            }
        } detail: {
            Text("Select a pattern")
                .foregroundStyle(.secondary)
        }
    }
}

private struct OnePagerDetail: View {
    let onePager: PatternOnePager
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                section("Overview", onePager.overview)
                section("When to use", onePager.whenText)
                if !onePager.template.isEmpty {
                    Text("Template").font(.headline)
                    CodeView(code: onePager.template, lang: .python)
                }
                section("Variations", onePager.variations)
                section("Checklist", onePager.checklist)
            }
            .padding()
        }
        .navigationTitle(onePager.pattern)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func section(_ title: String, _ body: String) -> some View {
        if !body.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                MarkdownContent(text: body)
            }
        }
    }
}
