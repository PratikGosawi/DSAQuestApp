import SwiftUI
import UIKit

/// Cheap confetti burst via CAEmitterLayer (UIViewRepresentable).
/// Toggle `trigger` (any changing value) to fire a burst.
struct ConfettiView: UIViewRepresentable {
    var trigger: Int

    func makeUIView(context: Context) -> ConfettiHostView { ConfettiHostView() }

    func updateUIView(_ uiView: ConfettiHostView, context: Context) {
        if context.coordinator.lastTrigger != trigger {
            context.coordinator.lastTrigger = trigger
            uiView.fire()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var lastTrigger = 0 }
}

final class ConfettiHostView: UIView {
    private let colors: [UIColor] = [
        UIColor(red: 0x23/255, green: 0x3E/255, blue: 0x42/255, alpha: 1),
        UIColor(red: 0x6F/255, green: 0xA0/255, blue: 0x8B/255, alpha: 1),
        UIColor(red: 0xD2/255, green: 0xDD/255, blue: 0xD4/255, alpha: 1),
        UIColor(red: 0xF4/255, green: 0xA8/255, blue: 0xB8/255, alpha: 1),
        UIColor(red: 0xF6/255, green: 0xD8/255, blue: 0x8F/255, alpha: 1),
        UIColor(red: 0xA8/255, green: 0xD8/255, blue: 0xE8/255, alpha: 1)
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }
    required init?(coder: NSCoder) { fatalError() }

    func fire() {
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: -12)
        emitter.emitterSize = CGSize(width: bounds.width, height: 1)
        emitter.emitterShape = .line
        emitter.beginTime = CACurrentMediaTime()

        emitter.emitterCells = colors.map { color in
            let cell = CAEmitterCell()
            cell.birthRate = 14
            cell.lifetime = 4
            cell.velocity = 220
            cell.velocityRange = 80
            cell.emissionLongitude = .pi
            cell.emissionRange = .pi / 5
            cell.spin = 3.5
            cell.spinRange = 4
            cell.scale = 0.5
            cell.scaleRange = 0.3
            cell.color = color.cgColor
            cell.contents = Self.rectImage(color: color).cgImage
            return cell
        }
        layer.addSublayer(emitter)
        // Stop emitting after a short burst; remove after particles fall.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { emitter.birthRate = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { emitter.removeFromSuperlayer() }
    }

    private static func rectImage(color: UIColor) -> UIImage {
        let size = CGSize(width: 8, height: 12)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
