// RepCalculatorTests.swift
// The200ClubTests

import XCTest
@testable import The200Club

final class RepCalculatorTests: XCTestCase {

    func testFixedRepRule() {
        let rule = RepRule(
            kind: .fixed, reps: 12, percent: nil, basis: nil,
            rounding: nil, minReps: nil, maxReps: nil, targetRir: nil, capPercent: nil
        )
        XCTAssertEqual(RepCalculator.calculateReps(for: rule, currentMax: 50), 12)
    }

    func testPercentOfMaxAppliesFloorClampingAndOffset() {
        let rule = RepRule(
            kind: .percentOfMax, reps: nil, percent: 0.50, basis: "current_max",
            rounding: "floor", minReps: 4, maxReps: 20, targetRir: nil, capPercent: nil
        )

        // floor(0.50 * 15) = 7
        XCTAssertEqual(RepCalculator.calculateReps(for: rule, currentMax: 15), 7)
        // Clamp lower bound to minReps (4)
        XCTAssertEqual(RepCalculator.calculateReps(for: rule, currentMax: 4), 4)
        // Clamp upper bound to maxReps (20)
        XCTAssertEqual(RepCalculator.calculateReps(for: rule, currentMax: 60), 20)
        // Stagnation offset +0.06 → floor(0.56 * 20) = 11
        XCTAssertEqual(
            RepCalculator.calculateReps(for: rule, currentMax: 20, volumeOffsetPercent: 0.06),
            11
        )
    }

    func testRIRTerminatedReturnsCap() {
        let rule = RepRule(
            kind: .rirTerminated, reps: nil, percent: nil, basis: nil,
            rounding: nil, minReps: nil, maxReps: nil, targetRir: 2, capPercent: 0.85
        )
        XCTAssertEqual(RepCalculator.calculateReps(for: rule, currentMax: 40), 34)
    }

    func testAdjustedSetsUsesRoundHalfUpAndMinimumOne() {
        // 5 * 0.5 = 2.5 → round half up → 3 (not 2)
        XCTAssertEqual(RepCalculator.adjustedSets(5, volumeMultiplier: 0.5), 3)
        // 7 * 0.5 = 3.5 → round half up → 4
        XCTAssertEqual(RepCalculator.adjustedSets(7, volumeMultiplier: 0.5), 4)
        // Minimum is 1 set
        XCTAssertEqual(RepCalculator.adjustedSets(1, volumeMultiplier: 0.2), 1)
        // Multiplier 1.0 preserves exact set count
        XCTAssertEqual(RepCalculator.adjustedSets(6, volumeMultiplier: 1.0), 6)
    }

    func testAdjustedEMOMMinutesMinimumTwo() {
        XCTAssertEqual(RepCalculator.adjustedEMOMMinutes(10, volumeMultiplier: 0.7), 7)
        XCTAssertEqual(RepCalculator.adjustedEMOMMinutes(3, volumeMultiplier: 0.3), 2)
    }

    func testStagnationOffsetProgressionAndReset() {
        // Eligible: completion >= 0.9, avgRPE <= 7.5, no new best
        XCTAssertEqual(
            RepCalculator.updatedStagnationOffset(
                currentOffset: 0.02, completionRatio: 0.95, averageRPE: 7.0, hasNewBest: false
            ),
            0.04,
            accuracy: 0.0001
        )
        // Capped at 0.06
        XCTAssertEqual(
            RepCalculator.updatedStagnationOffset(
                currentOffset: 0.06, completionRatio: 1.0, averageRPE: 6.5, hasNewBest: false
            ),
            0.06,
            accuracy: 0.0001
        )
        // Resets to 0 on new best
        XCTAssertEqual(
            RepCalculator.updatedStagnationOffset(
                currentOffset: 0.04, completionRatio: 1.0, averageRPE: 7.0, hasNewBest: true
            ),
            0.0,
            accuracy: 0.0001
        )
        // No change if RPE > 7.5
        XCTAssertEqual(
            RepCalculator.updatedStagnationOffset(
                currentOffset: 0.02, completionRatio: 1.0, averageRPE: 8.5, hasNewBest: false
            ),
            0.02,
            accuracy: 0.0001
        )
    }
}
