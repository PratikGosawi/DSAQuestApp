import SwiftUI
import SwiftData

/// Full-screen review session. Statement → reveal (tabbed content) → grade → next.
struct ArenaView: View {
    @Bindable var vm: ArenaSessionViewModel
    var onClose: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            (scheme == .dark ? AppTheme.darkBackground : AppTheme.lightBackground)
                .ignoresSafeArea()

            if vm.finished {
                SessionSummaryView(vm: vm, onClose: onClose)
            } else {
                sessionBody
            }
        }
    }

    @ViewBuilder private var sessionBody: some View {
        VStack(spacing: 0) {
            header
            if let problem = vm.currentProblem {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        problemHeader(problem)
                        switch vm.phase {
                        case .statement:
                            StatementCard(problem: problem)
                            Button {
                                withAnimation(.spring) { vm.reveal() }
                            } label: {
                                Label("Reveal answer", systemImage: "eye.fill")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                            .background(AppTheme.brandGradient, in: RoundedRectangle(cornerRadius: 16))
                            .foregroundStyle(.white)
                            .fontWeight(.semibold)
                        case .revealed(let tab):
                            RevealedContent(problem: problem, tab: tab) { vm.selectTab($0) }
                        case .graded:
                            EmptyView()
                        }
                    }
                    .padding()
                }
                if case .revealed = vm.phase {
                    GradeBar { vm.grade($0) }
                        .transition(.move(edge: .bottom))
                }
            }
        }
    }

    private var header: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(vm.progressText)
                .font(Typography.mono(14, weight: .semibold))
                .foregroundStyle(.secondary)
            Spacer()
            TimerPill(deadline: vm.deadline)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private func problemHeader(_ p: Problem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(p.difficulty.rawValue)
                    .font(.caption).fontWeight(.bold)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(p.difficulty.color.opacity(0.18), in: Capsule())
                    .foregroundStyle(p.difficulty.color)
                Text(p.pattern)
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(p.lang.rawValue)
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            Text(p.title)
                .font(Typography.display(22, weight: .bold))
        }
    }
}

private struct StatementCard: View {
    let problem: Problem
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MarkdownContent(text: problem.statement)
            if !problem.triggers.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("PATTERN TRIGGERS")
                        .font(.caption2).fontWeight(.bold).foregroundStyle(.tertiary)
                    FlowLayout(spacing: 6) {
                        ForEach(problem.triggers, id: \.self) { t in
                            Text(t)
                                .font(.caption2)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(AppTheme.brandSage.opacity(0.15), in: Capsule())
                        }
                    }
                }
            }
        }
        .padding()
        .glassCard()
    }
}

/// A pill showing remaining time, driven by TimelineView (wall-clock).
struct TimerPill: View {
    let deadline: Date
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, deadline.timeIntervalSince(context.date))
            let m = Int(remaining) / 60, s = Int(remaining) % 60
            Text(String(format: "%d:%02d", m, s))
                .font(Typography.mono(14, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(remaining < 30 ? AppTheme.hard : .secondary)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.white.opacity(0.06), in: Capsule())
        }
    }
}
