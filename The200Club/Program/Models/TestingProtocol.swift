// TestingProtocol.swift
// The200Club
//
// Three test protocols: Standard Max Test, Baseline Test, Final 200 Test.
// Source: pushup200_program.json — testing_protocol
//
// Note: The JSON keys are UPPER_SNAKE_CASE ("STANDARD_MAX_TEST", etc.),
// which requires explicit CodingKeys since they don't match Swift's
// camelCase convention even with .convertFromSnakeCase.

import Foundation

/// Container for all three test protocol definitions.
///
/// The JSON uses UPPER_SNAKE_CASE keys (`STANDARD_MAX_TEST`, etc.).
/// With `.convertFromSnakeCase`, these become `standardMaxTest`,
/// `baselineTest`, `final200Test` — matching our property names exactly.
/// No custom CodingKeys needed.
struct TestingProtocols: Codable, Sendable {
    let standardMaxTest: StandardMaxTest
    let baselineTest: BaselineTest
    let final200Test: Final200Test
}

// MARK: - Standard Max Test

/// The standard test used to measure current_max throughout the program.
/// Administered at regular intervals (every 7, 14, or 21 days by level).
struct StandardMaxTest: Codable, Sendable {
    let standardRef: String
    let attemptsPerSession: Int
    let preconditions: [String]

    /// Warmup reference keyed by level range (e.g., "1-8" → "WU_FOUNDATION").
    /// Uses String keys because level ranges like "1-8" aren't valid property names.
    let warmupRefByLevel: [String: String]

    let rampSets: RampSets
    let restBeforeTestSeconds: RestBeforeTestByLevel
    let terminate: String
    let recording: [String]
    let postTestCheck: PostTestCheck
}

/// Ramp-up sets performed before the actual max test.
struct RampSets: Codable, Sendable {
    let percentsOfPreviousMax: [Double]
    let restSeconds: Int
    let minReps: Int
    let maxReps: Int
    let unknownPreviousMaxReps: [Int]
}

/// Rest duration before a test, varying by level group.
///
/// Note: Property names match `.convertFromSnakeCase` output:
/// - `levels_1_16` → `levels116`
/// - `levels_17_40` → `levels1740`
struct RestBeforeTestByLevel: Codable, Sendable {
    let levels116: Int
    let levels1740: Int
}

/// Post-test checks and minimum gap before next session.
struct PostTestCheck: Codable, Sendable {
    let painNextMorning: Bool

    /// Minimum hours before next session, keyed by level range (e.g., "1-6" → 24).
    let minGapHoursToNextSessionByLevel: [String: Int]
}

// MARK: - Baseline Test

/// The initial test for new users to establish their starting level.
struct BaselineTest: Codable, Sendable {
    let standardRef: String
    let attempts: Int
    let warmupRef: String
    let rampSetsReps: [Int]
    let restBeforeTestSeconds: Int
    let stopEarlyRule: String
    let zeroResultAction: String
    let resultToLevel: String
    let capReps: Int
    let fatigueNoteCode: String
}

// MARK: - Final 200 Test

/// The ultimate test: 200 consecutive strict push-ups.
/// Only available at level 40 with specific eligibility criteria.
struct Final200Test: Codable, Sendable {
    let standardRef: String
    let requiredReps: Int
    let attemptsPerCycleMax: Int
    let eligibility: Final200Eligibility
    let taper: Final200Taper
    let preparation: Final200Preparation
    let warmupRef: String
    let restBeforeTestSeconds: Int
    let pacing: Final200Pacing
    let pauses: Final200Pauses
    let maxDurationSeconds: Int
    let invalidatingEvents: [String]
    let safetyStop: [String]
    let completion: String
    let record: [String]
    let afterFailedAttempt: AfterFailedAttempt
}

/// Eligibility criteria for attempting the final 200-rep test.
struct Final200Eligibility: Codable, Sendable {
    let confirmedMaxAtLeast: Int
    let level: Int
    let readiness: String
    let painMaxAtMost: Int
    let noIllnessDaysAtLeast: Int
}

/// Taper instructions before the final test.
struct Final200Taper: Codable, Sendable {
    let days: Int
    let volumeMultiplier: Double
    let lastKeySessionHoursBefore: Int
    let lightSessionsAllowed: Int
}

/// Physical preparation guidelines for test day.
struct Final200Preparation: Codable, Sendable {
    let sleepHoursMinPriorNight: Int
    let lastMealHoursBefore: [Int]
    let hydration: String
    let timeOfDay: String
    let surface: String
    let verification: String
}

/// Pacing targets for the final test.
///
/// All properties match `.convertFromSnakeCase` output — no custom CodingKeys needed.
struct Final200Pacing: Codable, Sendable {
    let targetSecondsPerRep: [Double]
    let first100RepsMinSecondsPerRep: Double

    /// Reps at which split times should be recorded (50, 100, 150, 200).
    let splitCheckpoints: [Int]
}

/// Pause rules during the final test.
struct Final200Pauses: Codable, Sendable {
    let position: String
    let maxSingleSeconds: Double
    let maxTotalSeconds: Int
}

/// What to do after a failed 200-rep attempt.
struct AfterFailedAttempt: Codable, Sendable {
    let minDaysBeforeRetry: Int
    let action: String
}
