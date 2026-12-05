// SafetyRules.swift
// The200Club
//
// Safety rules including pre-participation screening, red flags,
// pain scale, joint-specific rules, fatigue scales, and illness policy.
// Source: pushup200_program.json — safety_rules
//
// Safety rules have the highest priority in the adaptive algorithm.
// They must NEVER be overridden by the UI.

import Foundation

/// Complete safety rule system for the training program.
struct SafetyRules: Codable, Sendable {
    /// Legal disclaimer — the program is not medical treatment.
    let disclaimer: String

    let preParticipationScreen: PreParticipationScreen
    let redFlagsStopAndSeekMedicalEvaluation: [String]
    let painScale: PainScale
    let jointSpecific: JointSpecificRules
    let fatigueScales: FatigueScales
    let illness: IllnessRules
    let neverTrainThrough: [String]
}

// MARK: - Pre-Participation Screen

/// Questions to ask before the user begins the program.
/// Any "yes" answer requires medical clearance before training.
struct PreParticipationScreen: Codable, Sendable {
    let askBeforeStart: [String]
    let ifAnyYes: String
}

// MARK: - Pain Scale

/// The NRS 0-to-10 pain scale with action bands.
struct PainScale: Codable, Sendable {
    let name: String
    let bands: [PainBand]
}

/// A single band in the pain scale, defining the action to take.
struct PainBand: Codable, Sendable {
    /// Upper bound of this pain band (inclusive).
    let maxScore: Int

    /// Label for this band (e.g., "NORMAL_DISCOMFORT", "MODIFY").
    let label: String

    /// Action to take when pain is in this band.
    let action: String

    /// Hours within which pain must settle (band 0–2 only).
    let mustSettleWithinHours: Int?

    /// Whether to recheck pain at the next session (band 3–4 only).
    let recheckNextSession: Bool?

    /// Recheck instruction (band 5–6 only).
    let recheck: String?
}

// MARK: - Joint-Specific Rules

/// Pain thresholds and exercise modifications for specific joints.
///
/// The JSON uses dynamic keys ("shoulder", "elbow", "wrist"), so we
/// decode as a dictionary and provide typed access.
struct JointSpecificRules: Codable, Sendable {
    let shoulder: JointRule
    let elbow: JointRule
    let wrist: WristRule
}

/// Pain threshold and exercise modifications for a joint.
struct JointRule: Codable, Sendable {
    /// Pain score at which to stop exercises involving this joint.
    let painStopAt: Int

    /// Alternative exercises to swap in.
    let swapOptions: [String]

    /// Exercises to remove entirely.
    let remove: [String]
}

/// Wrist-specific rules (extends JointRule with a test-specific constraint).
struct WristRule: Codable, Sendable {
    let painStopAt: Int
    let swapOptions: [String]
    let remove: [String]

    /// Special rule: tests must use flat hands even if training uses handles.
    let testRule: String
}

// MARK: - Fatigue Scales

/// Definitions for fatigue, recovery, RPE, and sleep monitoring.
///
/// All properties match `.convertFromSnakeCase` output — no custom CodingKeys needed.
struct FatigueScales: Codable, Sendable {
    let fatigueScore: String
    let recoveryScore: String
    let sessionRpe: String
    /// Note: `.convertFromSnakeCase` converts `sleep_hours_avg_7d_low_flag`
    /// to `sleepHoursAvg7DLowFlag` (capital D, because "7d" splits as "7" + "D").
    let sleepHoursAvg7DLowFlag: Double
}

// MARK: - Illness Rules

/// Rules for training during and after illness.
struct IllnessRules: Codable, Sendable {
    /// No training with fever or below-the-neck symptoms.
    let systemicOrFeverRule: String

    /// Resume protocol after illness.
    let resume: String
}
