// LevelChangeLog.swift
// The200Club
//
// SwiftData model for level transition history.
// APPEND-ONLY — level changes are never modified or deleted.
//
// Records every level transition (advancement, regression, reassignment)
// for the progress timeline and audit trail.

import Foundation
import SwiftData

/// The reason a level change occurred.
enum LevelChangeReason: String, Codable, Sendable {
    /// Advanced to a higher level by meeting all R17 criteria.
    case advancement = "ADVANCEMENT"

    /// Regressed to a lower level after repeated performance drops.
    case regression = "REGRESSION"

    /// Level reassigned after a long training gap (R06).
    case reassignment = "REASSIGNMENT"

    /// Initial level set from baseline test.
    case baseline = "BASELINE"

    /// Manual level adjustment by the user.
    case manualAdjustment = "MANUAL_ADJUSTMENT"
}

@Model
final class LevelChangeLog {

    // MARK: - Identity

    /// Unique identifier for this level change.
    var changeId: UUID

    /// Date the level change occurred.
    var changedAt: Date

    // MARK: - Level Transition

    /// The level before the change.
    var fromLevel: Int

    /// The level after the change.
    var toLevel: Int

    /// Reason for the level change.
    var reason: String

    /// Which adaptive rule triggered this change (e.g., "R17", "R06").
    var triggeredByRule: String?

    // MARK: - Context

    /// The user's current max at the time of the change.
    var currentMaxAtTime: Int

    /// The confirmed max that triggered advancement (R17 only).
    var confirmedMax: Int?

    /// User's target milestone at the previous level.
    var previousTargetMilestone: Int

    /// User's new target milestone.
    var newTargetMilestone: Int

    // MARK: - Metadata

    /// Program version at the time of the change.
    var programVersion: String

    /// Any notes about the change.
    var notes: String

    /// Date this record was created.
    var createdAt: Date

    // MARK: - Initialization

    init(
        fromLevel: Int,
        toLevel: Int,
        reason: LevelChangeReason,
        triggeredByRule: String? = nil,
        currentMaxAtTime: Int,
        confirmedMax: Int? = nil,
        programVersion: String,
        notes: String = ""
    ) {
        self.changeId = UUID()
        self.changedAt = Date()
        self.fromLevel = fromLevel
        self.toLevel = toLevel
        self.reason = reason.rawValue
        self.triggeredByRule = triggeredByRule
        self.currentMaxAtTime = currentMaxAtTime
        self.confirmedMax = confirmedMax
        self.previousTargetMilestone = LevelCalculator.targetMilestone(forLevel: fromLevel)
        self.newTargetMilestone = LevelCalculator.targetMilestone(forLevel: toLevel)
        self.programVersion = programVersion
        self.notes = notes
        self.createdAt = Date()
    }

    // MARK: - Convenience

    /// Whether this was a positive change (level increased or stayed same).
    var isPositive: Bool {
        toLevel >= fromLevel
    }

    /// The typed reason for the change.
    var typedReason: LevelChangeReason? {
        LevelChangeReason(rawValue: reason)
    }
}
