// WorkoutLog.swift
// The200Club
//
// SwiftData model for completed workout records.
// This is an APPEND-ONLY log — completed workouts are never modified
// or deleted. This ensures data integrity and audit trail.
//
// Each log records what the user actually did, not what was prescribed.

import Foundation
import SwiftData

@Model
final class WorkoutLog {

    // MARK: - Identity

    /// Unique identifier for this workout.
    var workoutId: UUID

    // MARK: - Timing

    /// When the workout was started.
    var startedAt: Date

    /// When the workout was completed.
    var completedAt: Date

    /// Total duration in seconds.
    var durationSeconds: Int

    // MARK: - Session Reference

    /// Session ID from the program definition (e.g., "L13_S").
    var sessionId: String

    /// Session name (e.g., "Strength-reserve and control").
    var sessionName: String

    /// Session type.
    var sessionType: String

    /// User's level when this workout was performed.
    var levelAtTime: Int

    /// User's current max when this workout was performed.
    var currentMaxAtTime: Int

    // MARK: - Performance

    /// Total push-up reps completed across all blocks.
    var totalPushupReps: Int

    /// Total reps across all exercises (including accessories).
    var totalReps: Int

    /// User's self-reported RPE for the session (0–10).
    var sessionRPE: Double?

    /// Volume multiplier that was applied to this session.
    var volumeMultiplier: Double

    // MARK: - Block Details

    /// JSON-encoded array of completed block details.
    /// Uses a simple JSON format rather than a relationship to keep
    /// the append-only log self-contained.
    var blocksJSON: Data?

    // MARK: - Context

    /// Whether this was a deload session.
    var wasDeload: Bool

    /// Whether this was the first session after a test.
    var wasPostTest: Bool

    /// Any notes the user added.
    var notes: String

    // MARK: - Traceability

    /// Program version used to generate this workout.
    var programVersion: String

    /// Which adaptive rule was active when this workout was generated.
    var activeRuleId: String?

    // MARK: - Metadata

    /// Date this record was created (always equals completedAt).
    var createdAt: Date

    // MARK: - Initialization

    init(
        sessionId: String,
        sessionName: String,
        sessionType: String,
        levelAtTime: Int,
        currentMaxAtTime: Int,
        startedAt: Date,
        completedAt: Date,
        totalPushupReps: Int,
        totalReps: Int,
        sessionRPE: Double? = nil,
        volumeMultiplier: Double = 1.0,
        wasDeload: Bool = false,
        wasPostTest: Bool = false,
        notes: String = "",
        programVersion: String,
        activeRuleId: String? = nil
    ) {
        self.workoutId = UUID()
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.durationSeconds = Int(completedAt.timeIntervalSince(startedAt))
        self.sessionId = sessionId
        self.sessionName = sessionName
        self.sessionType = sessionType
        self.levelAtTime = levelAtTime
        self.currentMaxAtTime = currentMaxAtTime
        self.totalPushupReps = totalPushupReps
        self.totalReps = totalReps
        self.sessionRPE = sessionRPE
        self.volumeMultiplier = volumeMultiplier
        self.blocksJSON = nil
        self.wasDeload = wasDeload
        self.wasPostTest = wasPostTest
        self.notes = notes
        self.programVersion = programVersion
        self.activeRuleId = activeRuleId
        self.createdAt = completedAt
    }
}

// MARK: - Block Detail (for JSON encoding)

/// A completed block within a workout, stored as JSON in WorkoutLog.
struct CompletedBlock: Codable, Sendable {
    let exerciseId: String
    let setScheme: String
    let prescribedSets: Int
    let completedSets: Int
    let prescribedReps: Int?
    let actualReps: [Int]
    let rirTarget: Int
    let estimatedRIR: [Int]?
    let restSeconds: Int
    let loadPercentBW: Double?
    let notes: String?
}

extension WorkoutLog {

    /// Decodes the block details from JSON.
    var completedBlocks: [CompletedBlock] {
        guard let data = blocksJSON else { return [] }
        return (try? JSONDecoder().decode([CompletedBlock].self, from: data)) ?? []
    }

    /// Encodes completed blocks into JSON for storage.
    func setCompletedBlocks(_ blocks: [CompletedBlock]) {
        blocksJSON = try? JSONEncoder().encode(blocks)
    }

    /// Converts to the lightweight record type used by domain calculators.
    func toWorkoutRecord() -> WorkoutRecord {
        WorkoutRecord(
            date: completedAt,
            totalReps: totalReps,
            rpe: sessionRPE
        )
    }
}
