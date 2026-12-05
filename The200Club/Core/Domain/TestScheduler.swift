// TestScheduler.swift
// The200Club
//
// Pure functions for determining when tests should be scheduled
// and whether a user is eligible for various test types.
//
// Source of truth: pushup200_program.json — progression_rules.test_schedule,
// levels[].test_protocol, testing_protocol.FINAL_200_TEST.eligibility
//
// All functions are pure and independently testable.

import Foundation

/// Pure functions for test scheduling and eligibility checks.
enum TestScheduler {

    // MARK: - Test Interval

    /// Returns the number of days between scheduled tests for a given level.
    ///
    /// - Levels 1–6: 7 days
    /// - Levels 7–24: 14 days
    /// - Levels 25–40: 21 days
    ///
    /// - Parameter level: The user's current level (1–40).
    /// - Returns: Days between tests.
    static func testIntervalDays(forLevel level: Int) -> Int {
        switch level {
        case 1...6: return 7
        case 7...24: return 14
        default: return 21
        }
    }

    /// Returns the minimum days between two confirming tests.
    ///
    /// - Levels 1–6: 5 days
    /// - Levels 7–16: 10 days
    /// - Levels 17–40: 14 days
    ///
    /// - Parameter level: The user's current level (1–40).
    /// - Returns: Minimum days between confirming tests.
    static func confirmationIntervalDays(forLevel level: Int) -> Int {
        switch level {
        case 1...6: return 5
        case 7...16: return 10
        default: return 14
        }
    }

    // MARK: - Next Test Date

    /// Calculates the next scheduled test date.
    ///
    /// - Parameters:
    ///   - lastTestDate: Date of the most recent test (nil if no test yet).
    ///   - level: The user's current level.
    ///   - calendar: Calendar for date math.
    /// - Returns: The next scheduled test date.
    static func nextScheduledTestDate(
        lastTestDate: Date?,
        level: Int,
        calendar: Calendar = .autoupdatingCurrent
    ) -> Date? {
        guard let lastTest = lastTestDate else { return nil }
        let interval = testIntervalDays(forLevel: level)
        return calendar.date(byAdding: .day, value: interval, to: lastTest)
    }

    // MARK: - Manual Test Eligibility

    /// Checks whether the user can perform a manual test right now.
    ///
    /// A user can always test manually — the app should never prevent it.
    /// However, we provide guidance on whether it's recommended.
    ///
    /// - Parameters:
    ///   - lastTestDate: Date of the most recent test.
    ///   - today: Current date.
    ///   - level: Current level.
    ///   - painScore: Current pain score (0–10).
    ///   - fatigueScore: Current fatigue score (0–10).
    ///   - hoursRested: Hours since last training session.
    ///   - preTestRestHours: Required rest hours from level cycle.
    /// - Returns: Eligibility status with optional warning.
    static func manualTestEligibility(
        lastTestDate: Date?,
        today: Date,
        level: Int,
        painScore: Int,
        fatigueScore: Int,
        hoursRested: Double,
        preTestRestHours: Int
    ) -> TestEligibility {
        // Safety: never test with significant pain
        if painScore >= 5 {
            return .notRecommended(reason: .pain)
        }

        // Safety: never test with high fatigue
        if fatigueScore >= 8 {
            return .notRecommended(reason: .fatigue)
        }

        // Recommendation: adequate rest
        if hoursRested < Double(preTestRestHours) {
            return .notRecommended(reason: .insufficientRest)
        }

        // All good
        return .eligible
    }

    // MARK: - Final 200 Test Eligibility

    /// Checks eligibility for the Final 200 Test.
    ///
    /// Requirements:
    /// - Level 40
    /// - Confirmed max ≥ 195
    /// - Pain ≤ 2
    /// - No illness for 14+ days
    /// - Readiness: HIGH
    ///
    /// - Parameters:
    ///   - level: Current level.
    ///   - confirmedMax: Confirmed max from two valid tests.
    ///   - painScore: Current pain score.
    ///   - daysSinceIllness: Days since last illness (nil = no illness).
    ///   - recoveryScore: Current recovery score (0–10).
    /// - Returns: Whether the user is eligible.
    static func final200TestEligibility(
        level: Int,
        confirmedMax: Int?,
        painScore: Int,
        daysSinceIllness: Int?,
        recoveryScore: Int
    ) -> Final200EligibilityResult {
        var unmetCriteria: [String] = []

        if level < 40 {
            unmetCriteria.append("Must be Level 40 (currently \(level))")
        }

        if let max = confirmedMax, max < 195 {
            unmetCriteria.append("Confirmed max must be ≥ 195 (currently \(max))")
        } else if confirmedMax == nil {
            unmetCriteria.append("Need 2 valid tests to establish confirmed max")
        }

        if painScore > 2 {
            unmetCriteria.append("Pain must be ≤ 2 (currently \(painScore))")
        }

        if let days = daysSinceIllness, days < 14 {
            unmetCriteria.append("Must be illness-free for 14+ days (\(days) days)")
        }

        if recoveryScore < 7 {
            unmetCriteria.append("Recovery score must be ≥ 7 (currently \(recoveryScore))")
        }

        if unmetCriteria.isEmpty {
            return .eligible
        } else {
            return .notEligible(reasons: unmetCriteria)
        }
    }
}

// MARK: - Eligibility Types

/// Result of a manual test eligibility check.
enum TestEligibility: Sendable, Equatable {
    case eligible
    case notRecommended(reason: TestNotRecommendedReason)
}

/// Reason why a test is not recommended (but still allowed).
enum TestNotRecommendedReason: Sendable, Equatable {
    case pain
    case fatigue
    case insufficientRest
}

/// Result of a Final 200 Test eligibility check.
enum Final200EligibilityResult: Sendable, Equatable {
    case eligible
    case notEligible(reasons: [String])
}
