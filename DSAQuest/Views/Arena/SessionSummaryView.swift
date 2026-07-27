import SwiftUI

/// Terminal state of the Arena cover — the session recap.
struct SessionSummaryView: View {
    @Bindable var vm: ArenaSessionViewModel
    var onClose: () -> Void
    @State private var confetti = 0

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(AppTheme.easy)
            Text("Session complete")
                .font(Typography.display(28, weight: .bold))

            HStack(spacing: 28) {
                stat("Reviewed", "\(vm.gradedCount)")
                stat("XP earned", "+\(vm.earnedXP)")
                stat("Recall", "\(vm.accuracy)%")
            }
            .padding()
            .glassCard()

            Spacer()
            Button(action: onClose) {
                Text("Done")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .background(AppTheme.brandGradient, in: RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(.white)
            .padding(.horizontal)
        }
        .padding()
        .overlay(ConfettiView(trigger: confetti).allowsHitTesting(false))
        .onAppear {
            if vm.gradedCount > 0 {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                confetti += 1
            }
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(Typography.display(24, weight: .bold))
                .contentTransition(.numericText())
            Text(label)
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}
