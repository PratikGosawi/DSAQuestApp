import Testing
import Foundation
@testable import DSAQuest

/// Verifies the Swift FSRS port matches the JS formulas to the rounding step.
/// All expectations use `fuzz: false` for determinism.
struct FSRSEngineTests {

    // A fixed reference "now".
    let now = Date(timeIntervalSince1970: 1_700_000_000)

    @Test func factorIs19Over81() {
        #expect(abs(FSRSConstants.factor - 19.0 / 81.0) < 1e-9)
    }

    @Test func firstReviewSeedsStabilityFromWeights() {
        // reps == 0 -> S = W[g-1], D = initDifficulty(g).
        let s = FSRSEngine.grade(.fresh(), .good, fuzz: false, now: now)
        #expect(abs(s.S - roundTo2(FSRSConstants.W[2])) < 0.011) // good g=3 -> W[2]
        #expect(s.reps == 1)
        #expect(s.lastGrade == .good)
    }

    @Test func firstEasyUsesW3() {
        let s = FSRSEngine.grade(.fresh(), .easy, fuzz: false, now: now)
        #expect(abs(s.S - roundTo2(FSRSConstants.W[3])) < 0.011) // easy g=4 -> W[3]=13.8206
    }

    @Test func firstHardUsesW1() {
        let s = FSRSEngine.grade(.fresh(), .hard, fuzz: false, now: now)
        #expect(abs(s.S - roundTo2(FSRSConstants.W[1])) < 0.011) // hard g=2 -> W[1]=1.4003
    }

    @Test func failResetsToRelearnStep() {
        var srs = SRSState.fresh()
        srs.reps = 3; srs.S = 20; srs.D = 5; srs.last = now.addingTimeInterval(-86_400)
        let s = FSRSEngine.grade(srs, .fail, fuzz: false, now: now)
        #expect(s.interval == 0)
        #expect(s.lapses == 1)
        #expect(s.state == .learning)
        // due ~ 10 minutes out
        #expect(abs(s.due.timeIntervalSince(now) - 600) < 1)
    }

    @Test func stateThresholds() {
        #expect(FSRSEngine.stateOf(0, reps: 0) == .new)
        #expect(FSRSEngine.stateOf(3, reps: 2) == .learning)
        #expect(FSRSEngine.stateOf(7, reps: 2) == .review)
        #expect(FSRSEngine.stateOf(21, reps: 2) == .mastered)
        #expect(FSRSEngine.stateOf(100, reps: 5) == .mastered)
    }

    @Test func retrievabilityDecaysWithTime() {
        var srs = SRSState.fresh()
        srs.reps = 2; srs.S = 10; srs.last = now.addingTimeInterval(-5 * 86_400)
        let r = FSRSEngine.retrievability(srs, now: now)
        // R = (1 + factor * 5 / 10)^decay
        let expected = pow(1 + FSRSConstants.factor * 5 / 10, FSRSConstants.decay)
        #expect(abs(r - expected) < 1e-9)
        #expect(r > 0 && r < 1)
    }

    @Test func freshCardHasZeroHealth() {
        #expect(FSRSEngine.srsHealth(.fresh()) == 0)
    }

    @Test func goodReviewGrowsStabilityAndSchedules() {
        var srs = SRSState.fresh()
        srs.reps = 2; srs.S = 8; srs.D = 5; srs.last = now.addingTimeInterval(-8 * 86_400)
        let s = FSRSEngine.grade(srs, .good, fuzz: false, now: now)
        #expect(s.S > 8)             // stability grew
        #expect(s.interval >= 1)
        #expect(s.reps == 3)
        #expect(s.due > now)
    }

    @Test func intervalNeverExceedsMax() {
        var srs = SRSState.fresh()
        srs.reps = 5; srs.S = 500; srs.D = 2; srs.last = now.addingTimeInterval(-1 * 86_400)
        let s = FSRSEngine.grade(srs, .easy, fuzz: false, now: now)
        #expect(s.interval <= FSRSConstants.maxInterval)
    }

    @Test func difficultyStaysInBounds() {
        var srs = SRSState.fresh()
        srs.reps = 1; srs.S = 5; srs.D = 9.9; srs.last = now.addingTimeInterval(-2 * 86_400)
        let s = FSRSEngine.grade(srs, .fail, fuzz: false, now: now)
        #expect(s.D >= 1 && s.D <= 10)
    }

    private func roundTo2(_ x: Double) -> Double { (x * 100).rounded() / 100 }
}
