// ProgramLevel.swift
// The200Club
//
// Complete level definition (1 of 40) containing sessions, week templates,
// cycle parameters, variation/intensity policies, and all level-specific rules.
// Source: pushup200_program.json — levels[]
//
// Each level is self-contained: it defines everything needed to train a
// user whose current_max falls within that level's range.

import Foundation

/// A single level (1–40) in the training program.
///
/// Each level targets a 5-rep milestone and contains all the information
/// needed to generate workouts, schedule tests, evaluate progress, and
/// apply safety rules for a user at that level.
struct ProgramLevel: Codable, Sendable, Identifiable {
    var id: Int { level }

    /// Level number (1–40).
    let level: Int

    /// The milestone this level aims to achieve (5, 10, 15, ..., 200).
    let targetMilestone: Int

    /// The next milestone (same as targetMilestone until advancement).
    let nextMilestone: Int

    /// The milestone after the next one (nil for level 40).
    let followingMilestone: Int?

    /// Range of current_max values that place a user in this level.
    let currentMaxRange: MaxRange

    /// Which training phase this level belongs to.
    let phaseId: PhaseID

    /// The primary physiological goal of training at this level.
    let primaryPhysiologicalObjective: String

    /// Training emphases for this level (e.g., ["TECHNIQUE", "STRENGTH"]).
    let trainingEmphasis: [String]

    /// Number of push-up training days per week.
    let weeklyFrequencyPushupDays: Int

    /// Number of optional non-push-up support days per week.
    let optionalSupportDaysPerWeek: Int

    /// Number of complete rest days per week.
    let completeRestDaysPerWeek: Int

    /// Cycle parameters (length, pattern, test intervals).
    let cycle: CycleDefinition

    /// Which push-up variations to use at this level.
    let variationPolicy: VariationPolicy

    /// Intensity and RIR parameters for this level.
    let intensityPolicy: IntensityPolicy

    /// All session definitions available at this level.
    let sessions: [SessionDefinition]

    /// Week templates for build, alternating, and test weeks.
    let weekTemplates: WeekTemplates

    /// Target push-up volume per week.
    let weeklyVolumeTarget: WeeklyVolumeTarget

    /// Test scheduling parameters specific to this level.
    let testProtocol: LevelTestProtocol

    /// Rules for advancing to a higher level.
    let advancementRule: AdvancementRule

    /// Rules for regressing to a lower level.
    let regressionRule: RegressionRule

    /// Recovery and deload rules.
    let recoveryRule: RecoveryRule

    /// Recommended support training.
    let supportPlan: SupportPlan

    /// Level-specific coaching notes.
    let coachingNotes: [String]

    /// Look up a session definition by its ID.
    func session(withId sessionId: String) -> SessionDefinition? {
        sessions.first { $0.sessionId == sessionId }
    }
}

// MARK: - Max Range

/// The current_max range that maps to a given level.
struct MaxRange: Codable, Sendable {
    /// Minimum current_max for this level (inclusive).
    let min: Int

    /// Maximum current_max for this level (inclusive).
    let max: Int
}

// MARK: - Cycle Definition

/// Parameters defining the training cycle at a level.
struct CycleDefinition: Codable, Sendable {
    /// Total cycle length in days.
    let lengthDays: Int

    /// Ordered list of week template types within the cycle.
    /// Examples: ["test_week"], ["build_week", "test_week"],
    ///           ["build_week", "build_week_b", "test_week"]
    let pattern: [String]

    /// Days between scheduled tests.
    let testIntervalDays: Int

    /// Minimum days between two confirming test attempts.
    let confirmationTestIntervalDays: Int

    /// Required rest hours before a test.
    let preTestRestHours: Int

    /// Minimum hours between a test and the next training session.
    let minGapAfterTestHours: Int
}

// MARK: - Variation Policy

/// Which push-up variations to use for main work and testing at a level.
struct VariationPolicy: Codable, Sendable {
    /// Primary variation for training (e.g., "PU_STD", "PU_INCLINE").
    let primaryVariation: String

    /// Variation used for testing (always "PU_STD").
    let testVariation: String

    /// Whether incline push-ups are allowed as main work.
    let inclineMainWorkAllowed: Bool

    /// Reference to the floor transition rule (levels 1–4 only).
    let transitionToFloorRule: String?
}

// MARK: - Intensity Policy

/// Intensity and RIR parameters for a level.
struct IntensityPolicy: Codable, Sendable {
    /// Typical RIR range for training sets [min, max].
    let typicalRirRange: [Int]

    /// Maximum near-failure (RIR ≤ 1) sets allowed per cycle.
    let nearFailureSetsPerCycleMax: Int

    /// RIR 0 is only allowed in this context (always "TEST").
    let rir0AllowedOnlyIn: String

    /// Note about RIR estimation reliability.
    let estimateReliabilityNoteCode: String
}

// MARK: - Weekly Volume Target

/// Target push-up volume per week at a level.
struct WeeklyVolumeTarget: Codable, Sendable {
    let unit: String
    let formulaBasis: String
    let buildWeek: VolumeRange
    let buildWeekB: VolumeRange?
    let testWeekExcludingTest: VolumeRange
    let ratioBuildWeekToCurrentMaxAtMid: Double?
    let maxWeekOverWeekIncreaseRatio: Double
}

/// Volume at the min, mid, and max of a level's current_max range.
struct VolumeRange: Codable, Sendable {
    let atRangeMin: Int
    let atRangeMid: Int
    let atRangeMax: Int
}

// MARK: - Level Test Protocol

/// Test scheduling parameters specific to a level.
struct LevelTestProtocol: Codable, Sendable {
    /// Which test protocol to use.
    let protocolRef: String

    /// Days between tests.
    let intervalDays: Int

    /// Whether the test replaces a regular session.
    let replacesSession: Bool

    /// Ramp set percentages before the test.
    let rampSetPercentsOfPreviousMax: [Double]

    /// Rest seconds before starting the test.
    let restBeforeTestSeconds: Int
}

// MARK: - Advancement Rule

/// Criteria for advancing to a higher level.
///
/// Source: pushup200_program.json — levels[].advancement_rule
/// Advancement requires two confirming tests at or above the target
/// milestone, plus minimum completion, pain, fatigue, and RPE criteria.
/// All properties match `.convertFromSnakeCase` output — no custom CodingKeys needed.
struct AdvancementRule: Codable, Sendable {
    let ruleRef: String
    let targetMilestone: Int
    let confirmationTestsRequired: Int
    let minDaysBetweenConfirmingTests: Int

    /// Minimum completion ratio over the past 14 days.
    /// Note: `.convertFromSnakeCase` converts `min_completion_ratio_14d`
    /// to `minCompletionRatio14D` (capital D).
    let minCompletionRatio14D: Double

    let maxPainScore: Int
    let maxFatigueScore: Int
    let minRecoveryScore: Int
    let maxAvgSessionRpe: Double
    let maxLevelJump: Int

    /// Reference to a final gate test (level 40 only).
    let finalGateTest: String?

    /// Formula for calculating the new level after advancement.
    let formulaNewLevel: String

    /// Definition of confirmed_max (min of latest two valid tests).
    let confirmedMaxDefinition: String
}

// MARK: - Regression Rule

/// Rules for when and how a user regresses to a lower level.
struct RegressionRule: Codable, Sendable {
    let ruleRef: String

    /// Whether regression is enabled at this level (false for level 1).
    let enabled: Bool

    /// The floor value below which regression triggers.
    let levelFloor: Int

    /// Number of tests below floor needed to trigger regression.
    let triggerTests: Int

    /// Maximum value that counts as "below floor" (nil for level 1).
    let triggerBelowMax: Int?

    /// How many levels to regress.
    let regressLevels: Int

    /// Alternative action when regression isn't applicable (level 1).
    let alternateAction: String?
}

// MARK: - Recovery Rule

/// Rules for scheduled and autoregulated recovery at a level.
///
/// All properties match `.convertFromSnakeCase` output — no custom CodingKeys needed.
struct RecoveryRule: Codable, Sendable {
    let ruleRef: String

    /// Whether calendar-based deloads are scheduled (always false).
    let scheduledDeload: Bool

    let autoregulatedDeload: AutoregulatedDeload
    let reducedVolume: ReducedVolumeConfig
    let readinessGateDowngradeMultiplier: Double
    let maxDeloadsIn56DaysBeforeReview: Int

    /// Volume multiplier for the first session after a test.
    let postTestFirstSessionMultiplier: Double
}

/// Configuration for autoregulated (trigger-based) deloads.
struct AutoregulatedDeload: Codable, Sendable {
    let durationDays: Int
    let volumeMultiplier: Double
    let minRir: Int
    let failureAllowed: Bool
    let testFree: Bool
}

/// Configuration for reduced-volume periods.
struct ReducedVolumeConfig: Codable, Sendable {
    let volumeMultiplier: Double
    let durationSessions: Int
}

// MARK: - Support Plan

/// Recommended support training for a level.
struct SupportPlan: Codable, Sendable {
    let aerobicMinutesPerWeekMin: Int
    let aerobicIntensity: String
    let lowerBodySessionsPerWeek: Int
    let minHoursAerobicBeforeKeyPushupSession: Int
    let accessoryMaxMinutesPerSession: Int
    let accessoryMinRir: Int
    let recommended: [String]
    let optional: [String]
    let unnecessary: [String]
}
