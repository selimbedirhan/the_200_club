// LevelCalculatorTests.swift
// The200ClubTests

import XCTest
@testable import The200Club

final class LevelCalculatorTests: XCTestCase {

    func testLevelAssignmentBoundaries() {
        let cases: [(max: Int, expectedLevel: Int)] = [
            (-5, 1),
            (0, 1),
            (4, 1),
            (5, 2),
            (9, 2),
            (10, 3),
            (63, 13),
            (64, 13),
            (65, 14),
            (194, 39),
            (195, 40),
            (199, 40),
            (200, 40),
            (250, 40),
        ]

        for entry in cases {
            XCTAssertEqual(
                LevelCalculator.level(forCurrentMax: entry.max),
                entry.expectedLevel,
                "Expected max \(entry.max) → Level \(entry.expectedLevel)"
            )
        }
    }

    func testTargetAndFollowingMilestones() {
        XCTAssertEqual(LevelCalculator.targetMilestone(forLevel: 1), 5)
        XCTAssertEqual(LevelCalculator.targetMilestone(forLevel: 13), 65)
        XCTAssertEqual(LevelCalculator.targetMilestone(forLevel: 40), 200)

        XCTAssertEqual(LevelCalculator.nextMilestone(forLevel: 1), 5)
        XCTAssertEqual(LevelCalculator.followingMilestone(forLevel: 1), 10)
        XCTAssertEqual(LevelCalculator.followingMilestone(forLevel: 39), 200)
        XCTAssertNil(LevelCalculator.followingMilestone(forLevel: 40))
    }

    func testConfirmedMaxUsesMinimumOfLatestTwoTests() {
        XCTAssertNil(LevelCalculator.confirmedMax(fromLatestTests: []))
        XCTAssertNil(LevelCalculator.confirmedMax(fromLatestTests: [25]))
        XCTAssertEqual(LevelCalculator.confirmedMax(fromLatestTests: [25, 30]), 25)
        XCTAssertEqual(LevelCalculator.confirmedMax(fromLatestTests: [30, 27]), 27)
        XCTAssertEqual(LevelCalculator.confirmedMax(fromLatestTests: [10, 35, 32]), 32)
    }

    func testAdvancementLevelRespectsMaxJumpAndCap() {
        // Confirmed max 35 → level 8, from level 5 with maxJump 2 → capped at 7
        XCTAssertEqual(
            LevelCalculator.advancementLevel(currentLevel: 5, confirmedMax: 35, maxLevelJump: 2),
            7
        )
        // Confirmed max 26 → level 6, from level 5 with maxJump 2 → level 6
        XCTAssertEqual(
            LevelCalculator.advancementLevel(currentLevel: 5, confirmedMax: 26, maxLevelJump: 2),
            6
        )
        // Capped at level 40
        XCTAssertEqual(
            LevelCalculator.advancementLevel(currentLevel: 39, confirmedMax: 210, maxLevelJump: 3),
            40
        )
    }

    func testRegressionLevelUsesBestOfLatestTwoTests() {
        XCTAssertNil(LevelCalculator.regressionLevel(latestTwoTests: [18]))
        XCTAssertEqual(LevelCalculator.regressionLevel(latestTwoTests: [14, 18]), 4)
        XCTAssertEqual(LevelCalculator.regressionLevel(latestTwoTests: [18, 12]), 4)
    }
}
