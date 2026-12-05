// LevelCalculator.swift
// The200Club
//
// Pure functions for level assignment, milestone calculation, and
// level lookup from the program definition.
//
// Source of truth: pushup200_program.json — progression_rules.level_assignment
// Formula: current_level = min(40, floor(current_max / 5) + 1)
//
// All functions are static, pure, and independently testable.

import Foundation

/// Pure functions for calculating levels and milestones from a user's current max.
enum LevelCalculator {

    // MARK: - Level Assignment

    /// Calculates the level for a given current max.
    ///
    /// Formula: `min(40, floor(currentMax / 5) + 1)`
    ///
    /// - Parameter currentMax: The user's current maximum push-up count (≥ 0).
    /// - Returns: Level number (1–40).
    ///
    /// Examples:
    /// - 0 → Level 1
    /// - 4 → Level 1
    /// - 5 → Level 2
    /// - 63 → Level 13
    /// - 195 → Level 40
    /// - 250 → Level 40 (capped)
    static func level(forCurrentMax currentMax: Int) -> Int {
        guard currentMax >= 0 else { return 1 }
        return min(40, currentMax / 5 + 1)
    }

    /// Returns the target milestone for a given level.
    ///
    /// Formula: `5 × level`
    ///
    /// - Parameter level: Level number (1–40).
    /// - Returns: Target milestone (5, 10, 15, ..., 200).
    static func targetMilestone(forLevel level: Int) -> Int {
        5 * clampedLevel(level)
    }

    /// Returns the next milestone after the target.
    ///
    /// For levels 1–39, this equals the target milestone (the user must
    /// reach this milestone to advance). For level 40, it's 200.
    ///
    /// - Parameter level: Level number (1–40).
    /// - Returns: Next milestone.
    static func nextMilestone(forLevel level: Int) -> Int {
        targetMilestone(forLevel: level)
    }

    /// Returns the milestone two levels ahead, or nil for level 40.
    ///
    /// Formula: `5 × level + 5`
    ///
    /// - Parameter level: Level number (1–40).
    /// - Returns: Following milestone, or nil at level 40.
    static func followingMilestone(forLevel level: Int) -> Int? {
        let clamped = clampedLevel(level)
        guard clamped < 40 else { return nil }
        return 5 * clamped + 5
    }

    // MARK: - Level Lookup

    /// Finds the `ProgramLevel` definition for a given current max.
    ///
    /// - Parameters:
    ///   - currentMax: The user's current max.
    ///   - program: The loaded program definition.
    /// - Returns: The matching `ProgramLevel`, or nil if the program
    ///   has no level for this max (should never happen with valid data).
    static func programLevel(
        forCurrentMax currentMax: Int,
        in program: ProgramDefinition
    ) -> ProgramLevel? {
        let levelNumber = level(forCurrentMax: currentMax)
        return program.levels.first { $0.level == levelNumber }
    }

    /// Finds the `ProgramLevel` definition for a given level number.
    ///
    /// - Parameters:
    ///   - level: Level number (1–40).
    ///   - program: The loaded program definition.
    /// - Returns: The matching `ProgramLevel`, or nil if not found.
    static func programLevel(
        forLevel level: Int,
        in program: ProgramDefinition
    ) -> ProgramLevel? {
        let clamped = clampedLevel(level)
        return program.levels.first { $0.level == clamped }
    }

    // MARK: - Confirmed Max

    /// Calculates the confirmed max from the latest two valid tests.
    ///
    /// Definition: `min(latest_two_valid_tests)`
    /// The confirmed max is the conservative estimate — the minimum of the
    /// two most recent valid test results.
    ///
    /// - Parameter latestTwoTests: The two most recent valid test scores,
    ///   ordered chronologically (oldest first).
    /// - Returns: The confirmed max, or nil if fewer than 2 tests provided.
    static func confirmedMax(fromLatestTests latestTwoTests: [Int]) -> Int? {
        guard latestTwoTests.count >= 2 else { return nil }
        let lastTwo = latestTwoTests.suffix(2)
        return lastTwo.min()
    }

    // MARK: - Advancement

    /// Calculates the new level after advancement.
    ///
    /// Formula: `min(40, currentLevel + maxLevelJump, floor(confirmedMax / 5) + 1)`
    ///
    /// This prevents jumping too many levels at once, even if the confirmed
    /// max is far above the current target.
    ///
    /// - Parameters:
    ///   - currentLevel: The user's current level.
    ///   - confirmedMax: The confirmed max from two valid tests.
    ///   - maxLevelJump: Maximum levels to jump (from advancement rule).
    /// - Returns: The new level (always ≥ currentLevel, ≤ 40).
    static func advancementLevel(
        currentLevel: Int,
        confirmedMax: Int,
        maxLevelJump: Int
    ) -> Int {
        let fromMax = level(forCurrentMax: confirmedMax)
        let fromJump = clampedLevel(currentLevel) + maxLevelJump
        return min(40, min(fromJump, fromMax))
    }

    // MARK: - Regression

    /// Calculates the new level after regression.
    ///
    /// When the latest two valid tests are both below the level floor,
    /// regress to the level corresponding to the best of those two tests.
    ///
    /// - Parameters:
    ///   - latestTwoTests: The two most recent valid test scores.
    ///   - levelFloor: The minimum acceptable max for the current level.
    /// - Returns: The regressed level, or nil if regression doesn't apply.
    static func regressionLevel(latestTwoTests: [Int]) -> Int? {
        guard latestTwoTests.count >= 2 else { return nil }
        let lastTwo = Array(latestTwoTests.suffix(2))
        guard let best = lastTwo.max() else { return nil }
        return level(forCurrentMax: best)
    }

    // MARK: - Helpers

    /// Clamps a level number to 1–40.
    private static func clampedLevel(_ level: Int) -> Int {
        max(1, min(40, level))
    }
}
