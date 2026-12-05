// TestResultLog.swift
// The200Club
//
// SwiftData model for test results (baseline, standard max, final 200).
// APPEND-ONLY — test results are never modified or deleted.
//
// Each test records the score and context, enabling the adaptive
// algorithm to make decisions based on test history.

import Foundation
import SwiftData

/// The type of test that was performed.
enum TestType: String, Codable, Sendable {
    case baseline = "BASELINE"
    case standardMax = "STANDARD_MAX"
    case final200 = "FINAL_200"
}

@Model
final class TestResultLog {

    // MARK: - Identity

    /// Unique identifier for this test result.
    var testId: UUID

    // MARK: - Test Information

    /// Type of test performed.
    var testType: String

    /// The score achieved (number of push-ups completed).
    var score: Int

    /// Whether this was a valid test (met all standard criteria).
    var isValid: Bool

    /// Date and time the test was performed.
    var testedAt: Date

    // MARK: - Context

    /// User's level when this test was performed.
    var levelAtTime: Int

    /// User's previous max before this test.
    var previousMax: Int

    /// Whether this was a manually triggered test (vs scheduled).
    var wasManual: Bool

    /// Whether this test was a confirmation test (second test at milestone).
    var wasConfirmation: Bool

    // MARK: - Metrics

    /// Total duration of the test in seconds.
    var durationSeconds: Int?

    /// User's self-reported RPE for the test.
    var testRPE: Double?

    /// Pain score reported after the test (0–10).
    var painScoreAfter: Int?

    /// Whether pain was reported the next morning.
    var painNextMorning: Bool?

    // MARK: - Final 200 Specific

    /// Split times in seconds for the final 200 test checkpoints.
    /// JSON array of checkpoint times (at reps 50, 100, 150, 200).
    var splitTimesJSON: Data?

    // MARK: - Traceability

    /// Program version at the time of this test.
    var programVersion: String

    /// Any notes the user added about the test.
    var notes: String

    // MARK: - Metadata

    /// Date this record was created.
    var createdAt: Date

    // MARK: - Initialization

    init(
        testType: TestType,
        score: Int,
        isValid: Bool = true,
        testedAt: Date,
        levelAtTime: Int,
        previousMax: Int,
        wasManual: Bool = false,
        wasConfirmation: Bool = false,
        durationSeconds: Int? = nil,
        testRPE: Double? = nil,
        painScoreAfter: Int? = nil,
        notes: String = "",
        programVersion: String
    ) {
        self.testId = UUID()
        self.testType = testType.rawValue
        self.score = score
        self.isValid = isValid
        self.testedAt = testedAt
        self.levelAtTime = levelAtTime
        self.previousMax = previousMax
        self.wasManual = wasManual
        self.wasConfirmation = wasConfirmation
        self.durationSeconds = durationSeconds
        self.testRPE = testRPE
        self.painScoreAfter = painScoreAfter
        self.painNextMorning = nil
        self.splitTimesJSON = nil
        self.notes = notes
        self.programVersion = programVersion
        self.createdAt = testedAt
    }

    // MARK: - Convenience

    /// The test type as a typed enum value.
    var typedTestType: TestType? {
        TestType(rawValue: testType)
    }

    /// Converts to the lightweight record type used by domain calculators.
    func toTestRecord() -> TestRecord {
        TestRecord(date: testedAt, score: score)
    }
}
