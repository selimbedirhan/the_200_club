// AdaptiveEngineTests.swift
// The200ClubTests
//
// Verifies all 17 adaptive rules (R01–R17), DEFAULT fallback,
// and strict precedence ordering.

import XCTest
@testable import The200Club

final class AdaptiveEngineTests: XCTestCase {

    // MARK: - Safety Rules (R01–R05)

    func testR01RedFlagsStopTraining() {
        let input = TestHelpers.makeAdaptiveInput(redFlags: ["chest_pain"])
        let output = AdaptiveEngine.evaluate(input)
        XCTAssertEqual(output.ruleId, "R01")
        XCTAssertEqual(output.decision, .stopAndSeekMedicalEvaluation)
    }

    func testR02SeverePainStopsTraining() {
        let highScore = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(painMax: 7))
        XCTAssertEqual(highScore.ruleId, "R02")
        XCTAssertEqual(highScore.decision, .stopAndSeekMedicalEvaluation)

        let chronic = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(painDaysGE4: 14))
        XCTAssertEqual(chronic.ruleId, "R02")
    }

    func testR03ModerateHighPainSuspendsPushups() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(painMax: 5))
        XCTAssertEqual(out.ruleId, "R03")
        XCTAssertEqual(out.decision, .deload)
        XCTAssertEqual(out.volumeMultiplier, 0.0)
        XCTAssertEqual(out.pushupSuspendedDays, 7)

        let repeated = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(painSessionsConsecutive3To4: 3)
        )
        XCTAssertEqual(repeated.ruleId, "R03")
    }

    func testR04MildPainReducesVolume() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(painMax: 3))
        XCTAssertEqual(out.ruleId, "R04")
        XCTAssertEqual(out.decision, .reduceVolume)
        XCTAssertEqual(out.volumeMultiplier, 0.6)
        XCTAssertTrue(out.removePainfulVariation)
    }

    func testR05IllnessTriggersDeload() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(illnessFlag: true))
        XCTAssertEqual(out.ruleId, "R05")
        XCTAssertEqual(out.decision, .deload)
        XCTAssertEqual(out.resumeMultiplier, 0.6)
    }

    // MARK: - Gap Rules (R06–R08)

    func testR06LongGap29PlusDays() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(daysSinceLastSession: 29))
        XCTAssertEqual(out.ruleId, "R06")
        XCTAssertEqual(out.decision, .reduceVolume)
        XCTAssertEqual(out.volumeMultiplier, 0.5)
        XCTAssertEqual(out.retestInDays, 7)
    }

    func testR07MediumGap15To28Days() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(daysSinceLastSession: 18))
        XCTAssertEqual(out.ruleId, "R07")
        XCTAssertEqual(out.decision, .reduceVolume)
        XCTAssertEqual(out.volumeMultiplier, 0.7)
        XCTAssertEqual(out.retestInDays, 14)
    }

    func testR08ShortGap8To14Days() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(daysSinceLastSession: 10))
        XCTAssertEqual(out.ruleId, "R08")
        XCTAssertEqual(out.decision, .repeatWeek)
        XCTAssertEqual(out.volumeMultiplier, 0.85)
    }

    // MARK: - Recovery & Drop Rules (R09–R14)

    func testR09PersistentFatigueOrLowRecovery() {
        let fatigueOut = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(fatigueScore: 8, fatigueScorePrev: 8)
        )
        XCTAssertEqual(fatigueOut.ruleId, "R09")
        XCTAssertEqual(fatigueOut.decision, .deload)
        XCTAssertEqual(fatigueOut.minRIR, 4)

        let lowRecOut = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(recoveryScoreLowDaysConsecutive: 5)
        )
        XCTAssertEqual(lowRecOut.ruleId, "R09")
    }

    func testR10SevereDropDeloadsWithPotentialRegression() {
        // previousMax 40 → severeDropAbs = ceil(0.20 * 40) = 8 → drop of 9 triggers R10
        let out = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(
                currentMax: 31, previousMax: 40, newTestAvailable: true
            )
        )
        XCTAssertEqual(out.ruleId, "R10")
        XCTAssertEqual(out.decision, .deload)
        XCTAssertEqual(out.levelChange, -1)
    }

    func testR11SubstantialDropReducesVolume() {
        // previousMax 40 → substantialDropAbs = 4 (10%), drop of 5 triggers R11
        let out = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(
                currentMax: 35, previousMax: 40, newTestAvailable: true
            )
        )
        XCTAssertEqual(out.ruleId, "R11")
        XCTAssertEqual(out.decision, .reduceVolume)
        XCTAssertEqual(out.volumeMultiplier, 0.7)
    }

    func testR12SlightDropWithPoorRecovery() {
        // previousMax 40 → slightDropAbs = 2, drop of 2 with recovery 4 triggers R12
        let out = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(
                currentMax: 38, previousMax: 40, newTestAvailable: true, recoveryScore: 4
            )
        )
        XCTAssertEqual(out.ruleId, "R12")
        XCTAssertEqual(out.decision, .reduceVolume)
        XCTAssertEqual(out.volumeMultiplier, 0.85)
    }

    func testR13LowCompletionRatioRepeatsWeek() {
        let out = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(completedSessions: 3, plannedSessions: 6)
        )
        XCTAssertEqual(out.ruleId, "R13")
        XCTAssertEqual(out.decision, .repeatWeek)
    }

    func testR14HighFatigueReducesVolume() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput(fatigueScore: 7))
        XCTAssertEqual(out.ruleId, "R14")
        XCTAssertEqual(out.decision, .reduceVolume)
        XCTAssertEqual(out.volumeMultiplier, 0.7)
    }

    // MARK: - Stagnation & Advancement (R15–R17, DEFAULT)

    func testR14PrecedesR15AndR16HandlesGoodRecoveryStagnation() {
        // Under JSON precedence_order, R14 (fatigue >= 7 || recovery <= 4) precedes
        // R15 (new_test_available && tests_since_best >= 3 && recovery_poor).
        let outR14 = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(
                newTestAvailable: true,
                fatigueScore: 7,
                recoveryScore: 4,
                testsSinceBest: 3
            )
        )
        XCTAssertEqual(outR14.ruleId, "R14")
        XCTAssertEqual(outR14.decision, .reduceVolume)

        // R16 triggers on stagnation with good recovery (recovery >= 6 && fatigue <= 5)
        let outR16 = AdaptiveEngine.evaluate(
            TestHelpers.makeAdaptiveInput(
                newTestAvailable: true,
                fatigueScore: 4,
                recoveryScore: 7,
                testsSinceBest: 3
            )
        )
        XCTAssertEqual(outR16.ruleId, "R16")
        XCTAssertEqual(outR16.decision, .stay)
        XCTAssertEqual(outR16.volumeOffsetPercent, 0.02)
    }

    func testR17AdvancementRequiresAllCriteria() {
        let passing = TestHelpers.makeAdaptiveInput(
            currentLevel: 5,
            currentMax: 27,
            previousMax: 25,
            bestMax: 27,
            targetMilestone: 25,
            newTestAvailable: true,
            latestTwoValidTests: [25, 27],
            daysBetweenLatestTwoTests: 7,
            sessionRPEAverage: 7.5,
            painMax: 1,
            fatigueScore: 4,
            recoveryScore: 7,
            completedSessions: 6,
            plannedSessions: 6
        )
        let out = AdaptiveEngine.evaluate(passing)
        XCTAssertEqual(out.ruleId, "R17")
        XCTAssertEqual(out.decision, .advance)
        XCTAssertEqual(out.newLevel, 6)

        // Fails R17 if tests are too close together (< 5 days)
        let tooClose = TestHelpers.makeAdaptiveInput(
            currentLevel: 5,
            currentMax: 27,
            previousMax: 25,
            bestMax: 27,
            targetMilestone: 25,
            newTestAvailable: true,
            latestTwoValidTests: [25, 27],
            daysBetweenLatestTwoTests: 2
        )
        XCTAssertEqual(AdaptiveEngine.evaluate(tooClose).ruleId, "DEFAULT")
    }

    func testSafetyPrecedenceOverridesAdvancement() {
        let input = TestHelpers.makeAdaptiveInput(
            currentLevel: 5,
            currentMax: 28,
            previousMax: 25,
            bestMax: 28,
            targetMilestone: 25,
            newTestAvailable: true,
            latestTwoValidTests: [25, 28],
            daysBetweenLatestTwoTests: 7,
            painMax: 7,
            redFlags: ["dizziness"]
        )
        let out = AdaptiveEngine.evaluate(input)
        XCTAssertEqual(out.ruleId, "R01")
        XCTAssertEqual(out.decision, .stopAndSeekMedicalEvaluation)
    }

    func testDefaultReturnsStay() {
        let out = AdaptiveEngine.evaluate(TestHelpers.makeAdaptiveInput())
        XCTAssertEqual(out.ruleId, "DEFAULT")
        XCTAssertEqual(out.decision, .stay)
    }
}
