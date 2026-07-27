import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Query private var problems: [Problem]
    @Query private var logEntries: [ReviewLogEntry]
    @Query private var settingsList: [AppSettingsModel]
    @Query private var miscList: [MiscState]

    @State private var session: ArenaSessionViewModel?
    @Environment(\.colorScheme) private var scheme

    private var settings: AppSettingsModel { settingsList.first ?? AppSettingsModel() }
    private var misc: MiscState { miscList.first ?? MiscState() }

    private var log: [ReviewLogEntry] { logEntries }
    private var due: [Problem] {
        problems.filter { $0.srs.reps > 0 && $0.srs.due <= .now }.sorted { $0.srs.due < $1.srs.due }
    }
    private var learning: [Problem] { problems.filter { $0.srs.state == .learning } }
    private var mastered: [Problem] { problems.filter { $0.srs.state == .mastered } }
    private var newCount: Int { problems.filter { $0.srs.reps == 0 }.count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    HeroCard(problems: problems, log: log, settings: settings)
                    startButton
                    queueSection("Due now", "clock.arrow.circlepath", due, tint: AppTheme.hard)
                    queueSection("Learning", "hourglass", learning, tint: AppTheme.medium)
                    queueSection("Mastered", "checkmark.seal.fill", mastered, tint: AppTheme.easy)
                    if newCount > 0 {
                        Text("\(newCount) new card\(newCount == 1 ? "" : "s") waiting to be introduced")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .background((scheme == .dark ? AppTheme.darkBackground : AppTheme.lightBackground).ignoresSafeArea())
            .navigationTitle("DSA Quest")
            .fullScreenCover(item: $session) { vm in
                ArenaView(vm: vm) { session = nil }
            }
        }
    }

    private var startButton: some View {
        Button {
            let queue = QueueBuilder.buildReviewQueue(problems: problems, settings: settings, misc: misc)
            guard !queue.isEmpty else { return }
            session = ArenaSessionViewModel(mode: .review, queue: queue, problems: problems, settings: settings, context: context)
        } label: {
            let queueCount = QueueBuilder.buildReviewQueue(problems: problems, settings: settings, misc: misc).count
            Label(queueCount > 0 ? "Start Review · \(queueCount) cards" : "All caught up 🎉",
                  systemImage: "bolt.fill")
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
        .background(AppTheme.brandGradient, in: RoundedRectangle(cornerRadius: 18))
        .foregroundStyle(.white)
    }

    @ViewBuilder
    private func queueSection(_ title: String, _ symbol: String, _ items: [Problem], tint: Color) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("\(title) · \(items.count)", systemImage: symbol)
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundStyle(tint)
                ForEach(items) { p in
                    ProblemRow(problem: p)
                }
            }
        }
    }
}

private struct ProblemRow: View {
    let problem: Problem
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(problem.difficulty.color)
                .frame(width: 4, height: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text(problem.title).font(.subheadline).fontWeight(.medium).lineLimit(1)
                HStack(spacing: 6) {
                    Text(problem.pattern).font(.caption2).foregroundStyle(.secondary)
                    if problem.srs.reps > 0 {
                        MemoryBar(health: problem.health(), showLabel: false)
                            .frame(width: 60)
                    }
                }
            }
            Spacer()
            Text(problem.srs.state.rawValue.capitalized)
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(12)
        .glassCard(cornerRadius: 14)
    }
}
