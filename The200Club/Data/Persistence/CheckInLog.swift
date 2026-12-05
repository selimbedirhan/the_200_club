// CheckInLog.swift
// The200Club
//
// SwiftData model for daily readiness check-ins.
// APPEND-ONLY — check-ins are never modified or deleted.
//
// Check-ins capture the user's subjective readiness before training.
// This data feeds into the adaptive algorithm and readiness evaluator.

import Foundation
import SwiftData

@Model
final class CheckInLog {

    // MARK: - Identity

    /// Unique identifier for this check-in.
    var checkInId: UUID

    /// Date and time of the check-in.
    var checkedInAt: Date

    // MARK: - Subjective Scores

    /// Pain score (0=none, 10=worst imaginable).
    /// Uses NRS (Numeric Rating Scale) as defined in safety_rules.pain_scale.
    var painScore: Int

    /// Pain location description (optional free text).
    var painLocation: String

    /// Next-day pain score from the previous session (0–10).
    var painNextDayScore: Int

    /// Fatigue score (0=none, 10=extreme).
    var fatigueScore: Int

    /// Recovery score (0=poor, 10=excellent).
    var recoveryScore: Int

    /// Hours of sleep in the last 24 hours.
    var sleepHours: Double

    // MARK: - Flags

    /// Whether the user is currently ill.
    var illnessFlag: Bool

    /// Any red flags reported (chest pain, dizziness, etc.).
    var redFlagsJSON: Data?

    // MARK: - Readiness Result

    /// The computed readiness level from the evaluator.
    var readinessLevel: String

    /// The recommended volume multiplier from the evaluator.
    var recommendedVolumeMultiplier: Double

    // MARK: - Context

    /// User's level at the time of check-in.
    var levelAtTime: Int

    /// Any notes the user added.
    var notes: String

    // MARK: - Metadata

    /// Date this record was created.
    var createdAt: Date

    // MARK: - Initialization

    init(
        painScore: Int = 0,
        painLocation: String = "",
        painNextDayScore: Int = 0,
        fatigueScore: Int = 5,
        recoveryScore: Int = 5,
        sleepHours: Double = 7,
        illnessFlag: Bool = false,
        readinessLevel: String = "",
        recommendedVolumeMultiplier: Double = 1.0,
        levelAtTime: Int = 1,
        notes: String = ""
    ) {
        self.checkInId = UUID()
        self.checkedInAt = Date()
        self.painScore = painScore
        self.painLocation = painLocation
        self.painNextDayScore = painNextDayScore
        self.fatigueScore = fatigueScore
        self.recoveryScore = recoveryScore
        self.sleepHours = sleepHours
        self.illnessFlag = illnessFlag
        self.redFlagsJSON = nil
        self.readinessLevel = readinessLevel
        self.recommendedVolumeMultiplier = recommendedVolumeMultiplier
        self.levelAtTime = levelAtTime
        self.notes = notes
        self.createdAt = Date()
    }

    // MARK: - Convenience

    /// Decoded red flags array.
    var redFlags: [String] {
        guard let data = redFlagsJSON else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    /// Encodes red flags for storage.
    func setRedFlags(_ flags: [String]) {
        redFlagsJSON = try? JSONEncoder().encode(flags)
    }
}
