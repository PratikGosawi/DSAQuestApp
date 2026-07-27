import Foundation

/// FSRS-4.5 default weights and constants — ported verbatim from the web app.
enum FSRSConstants {
    /// W[0…16] — the 17 default FSRS-4.5 weights.
    static let W: [Double] = [
        0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031,
        1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755
    ]

    static let decay: Double = -0.5
    /// 0.9^(1/decay) - 1  ==  19/81 — makes I(0.9) === S.
    static let factor: Double = pow(0.9, 1.0 / decay) - 1

    static let maxInterval: Int = 180   // days
    static let dayMillis: Double = 86_400_000

    /// Seconds budgeted per card in a normal review / boss session.
    static let sessionPerCard: TimeInterval = 5 * 60
    static let bossPerCard: TimeInterval = 4 * 60
}
