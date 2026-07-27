import SwiftUI

/// A reusable circular progress ring — `Circle().trim` + gradient stroke.
struct RingProgressView<Center: View>: View {
    var progress: Double            // 0…1
    var lineWidth: CGFloat = 10
    var gradient: AngularGradient
    var trackColor: Color = Color.white.opacity(0.08)
    @ViewBuilder var center: () -> Center

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.0001, min(1, progress)))
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: progress)
            center()
        }
    }
}

extension RingProgressView where Center == EmptyView {
    init(progress: Double, lineWidth: CGFloat = 10, gradient: AngularGradient, trackColor: Color = Color.white.opacity(0.08)) {
        self.init(progress: progress, lineWidth: lineWidth, gradient: gradient, trackColor: trackColor) { EmptyView() }
    }
}

extension AngularGradient {
    static func brand(_ color: Color) -> AngularGradient {
        AngularGradient(colors: [color.opacity(0.5), color], center: .center)
    }
}
