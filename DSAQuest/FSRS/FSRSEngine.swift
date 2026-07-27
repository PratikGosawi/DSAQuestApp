import Foundation

/// Pure, stateless FSRS-4.5 engine. Verbatim port of the web app's SRS math:
/// same weights, decay/factor constants, clamp bounds, 10-min relearn step on
/// Fail, and S≥21 mastered / S≥7 review thresholds. No SwiftData dependency —
/// fully unit-testable in isolation.
enum FSRSEngine {
    typealias W = FSRSConstants

    // MARK: - Helpers

    static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        min(hi, max(lo, x))
    }

    /// Retrievability R decays with elapsed time since last review.
    static func retrievability(_ srs: SRSState, now: Date = .now) -> Double {
        guard srs.reps > 0, srs.S > 0, let last = srs.last else { return 0 }
        let t = max(0, now.timeIntervalSince(last)) / 86_400 // days
        return pow(1 + W.factor * t / srs.S, W.decay)
    }

    static func fsrsInterval(_ S: Double, retention: Double) -> Double {
        (S / W.factor) * (pow(retention, 1 / W.decay) - 1)
    }

    static func initDifficulty(_ g: Int) -> Double {
        clamp(W.W[4] - Double(g - 3) * W.W[5], 1, 10)
    }

    static func nextDifficulty(_ D: Double, _ g: Int) -> Double {
        let d = D - W.W[6] * Double(g - 3)
        return clamp(W.W[7] * initDifficulty(3) + (1 - W.W[7]) * d, 1, 10)
    }

    static func nextRecallStability(_ D: Double, _ S: Double, _ R: Double, _ g: Int) -> Double {
        let hardPenalty = g == 2 ? W.W[15] : 1
        let easyBonus = g == 4 ? W.W[16] : 1
        return S * (1 + exp(W.W[8]) * (11 - D) * pow(S, -W.W[9])
                    * (exp(W.W[10] * (1 - R)) - 1) * hardPenalty * easyBonus)
    }

    static func nextForgetStability(_ D: Double, _ S: Double, _ R: Double) -> Double {
        min(S, W.W[11] * pow(D, -W.W[12]) * (pow(S + 1, W.W[13]) - 1) * exp(W.W[14] * (1 - R)))
    }

    static func stateOf(_ S: Double, reps: Int) -> SRSStateName {
        if reps == 0 { return .new }
        if S >= 21 { return .mastered }
        if S >= 7 { return .review }
        return .learning
    }

    // MARK: - Grading

    /// Grade a card. `fuzz` applies ±5% anti-clumping (default true), which uses
    /// randomness; pass `false` for deterministic tests.
    static func grade(
        _ srs: SRSState,
        _ grade: Grade,
        retention: Double = 0.9,
        fuzz: Bool = true,
        now: Date = .now
    ) -> SRSState {
        let g = grade.num
        var D = srs.D == 0 ? 5 : srs.D
        var S = srs.S
        let reps = srs.reps
        let lapses = srs.lapses

        if reps == 0 || S == 0 {
            S = W.W[g - 1]
            D = initDifficulty(g)
        } else {
            let R = retrievability(srs, now: now)
            D = nextDifficulty(D, g)
            S = g == 1 ? nextForgetStability(D, S, R) : nextRecallStability(D, S, R, g)
        }
        S = clamp(S, 0.1, Double(W.maxInterval) * 4)

        var out = SRSState()
        out.algo = "fsrs"
        out.D = (D * 100).rounded() / 100
        out.S = (S * 100).rounded() / 100
        out.reps = reps + 1
        out.lastGrade = grade
        out.last = now

        if g == 1 {
            // Again -> 10-min relearn step (session requeues it).
            out.lapses = lapses + 1
            out.interval = 0
            out.due = now.addingTimeInterval(10 * 60)
            out.state = .learning
            return out
        }

        var ivl = fsrsInterval(S, retention: retention)
        if fuzz && ivl >= 3 {
            ivl *= 1 + (Double.random(in: 0..<1) * 0.1 - 0.05) // ±5%
        }
        let interval = Int(clamp(ivl.rounded(), 1, Double(W.maxInterval)))
        out.lapses = lapses
        out.interval = interval
        out.due = now.addingTimeInterval(Double(interval) * 86_400)
        out.state = stateOf(S, reps: reps + 1)
        return out
    }

    /// Live memory health = retrievability right now.
    static func srsHealth(_ srs: SRSState, now: Date = .now) -> Double {
        guard srs.reps > 0 else { return 0 }
        return retrievability(srs, now: now)
    }
}
