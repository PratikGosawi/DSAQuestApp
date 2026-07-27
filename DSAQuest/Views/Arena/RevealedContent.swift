import SwiftUI

/// The tabbed reveal area (Flashcards / Q&A / Theory / Diagram / Code).
struct RevealedContent: View {
    let problem: Problem
    let tab: ArenaTab
    var onSelect: (ArenaTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            tabStrip
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .glassCard()
        }
    }

    private var tabStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ArenaTab.allCases) { t in
                    Button { onSelect(t) } label: {
                        Label(t.rawValue, systemImage: t.sfSymbol)
                            .font(.caption).fontWeight(.semibold)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(t == tab ? AnyShapeStyle(AppTheme.brandGradient) : AnyShapeStyle(Color.white.opacity(0.06)),
                                        in: Capsule())
                            .foregroundStyle(t == tab ? .white : .secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .flashcards:
            FlashcardDeck(pairs: problem.qaPairs, fallback: problem.qaMarkdown)
        case .qa:
            if problem.qaMarkdown.isEmpty {
                Text("No Q&A table.").foregroundStyle(.secondary)
            } else {
                MarkdownContent(text: problem.qaMarkdown)
            }
        case .theory:
            MarkdownContent(text: problem.theory.isEmpty ? "_No theory notes._" : problem.theory)
        case .diagram:
            if problem.diagramAscii.isEmpty {
                Text("No diagram.").foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(problem.diagramAscii)
                        .font(Typography.mono(12))
                        .textSelection(.enabled)
                }
            }
        case .code:
            CodeView(code: problem.code, lang: problem.lang)
        }
    }
}

/// Swipeable flip-card deck of Q&A pairs.
struct FlashcardDeck: View {
    let pairs: [QAPair]
    let fallback: String
    @State private var index = 0

    var body: some View {
        if pairs.isEmpty {
            MarkdownContent(text: fallback.isEmpty ? "_No flashcards._" : fallback)
        } else {
            VStack(spacing: 12) {
                TabView(selection: $index) {
                    ForEach(Array(pairs.enumerated()), id: \.offset) { i, pair in
                        FlipCard(front: pair.q, back: pair.a)
                            .padding(.horizontal, 4)
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(minHeight: 200)
                Text("\(index + 1) of \(pairs.count) · tap to flip")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
        }
    }
}

struct FlipCard: View {
    let front: String
    let back: String
    @State private var flipped = false

    var body: some View {
        ZStack {
            face(text: front, tag: "Q", tint: AppTheme.brandSage)
                .opacity(flipped ? 0 : 1)
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (0, 1, 0))
            face(text: back, tag: "A", tint: AppTheme.easy)
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : -180), axis: (0, 1, 0))
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: flipped)
        .onTapGesture { flipped.toggle() }
    }

    private func face(text: String, tag: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tag)
                .font(.caption2).fontWeight(.black)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(tint.opacity(0.2), in: Capsule())
                .foregroundStyle(tint)
            Text((try? AttributedString(markdown: text)) ?? AttributedString(text))
                .font(.callout)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(18)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(tint.opacity(0.3)))
    }
}
