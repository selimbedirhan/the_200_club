// ProgressionRules.swift
// The200Club
//
// Global progression rules that apply across all levels.
// Source: pushup200_program.json — progression_rules

import Foundation

/// Global rules governing level assignment, rep calculation, volume
/// progression, testing schedule, missed sessions, and the incline ladder.
struct ProgressionRules: Codable, Sendable {
    let levelAssignment: LevelAssignment
    let repRounding: RepRounding
    let volumeMultiplierRule: VolumeMultiplierRule
    let withinCycleProgression: WithinCycleProgression
    let variableOrder: [String]
    let weeklyIncreaseCap: Double
    let testSchedule: TestSchedule
    let postTestShiftRule: String
    let missedSessionRules: MissedSessionRules
    let inclineLadder: InclineLadder
}

// MARK: - Level Assignment

/// Formula and examples for calculating the user's current level from their max.
///
/// Source: pushup200_program.json — progression_rules.level_assignment
/// Formula: current_level = min(40, floor(current_max / 5) + 1)
struct LevelAssignment: Codable, Sendable {
    let formula: String
    let targetMilestoneFormula: String
    let nextMilestoneFormula: String
    let followingMilestoneFormula: String
    let programCompleteWhen: String
    let examples: [LevelAssignmentExample]
}

/// A worked example of the level assignment formula.
struct LevelAssignmentExample: Codable, Sendable {
    let currentMax: Int
    let currentLevel: Int
    let targetMilestone: Int
    let nextMilestone: Int?
    let followingMilestone: Int?
}

// MARK: - Rep Rounding

/// Rule for how calculated reps are rounded and clamped.
struct RepRounding: Codable, Sendable {
    let rule: String
    let rounding: String
    let units: String
}

// MARK: - Volume Multiplier Rule

/// Rules for how volume multipliers affect sets, EMOM minutes, etc.
struct VolumeMultiplierRule: Codable, Sendable {
    let setsEffective: String
    let emomMinutesEffective: String
    let clusterCountUnchanged: Bool
    let weightedLoadUnchanged: Bool
    let lightSessionsUnaffectedByDeloadMultiplierAboveOne: Bool
}

// MARK: - Within-Cycle Progression

/// Rules for progressive overload within a training cycle when stagnating.
///
/// Source: pushup200_program.json — progression_rules.within_cycle_progression
/// When a user stagnates (good completion but no new best), add +2% to
/// the percent prescriptions per cycle, capped at +6%.
struct WithinCycleProgression: Codable, Sendable {
    let stagnationOffset: StagnationOffset
    let repsFormulaWithOffset: String
}

/// Conditions and cap for the stagnation volume offset.
struct StagnationOffset: Codable, Sendable {
    let condition: String
    let action: String
    let cap: Double
}

// MARK: - Test Schedule

/// How often tests are scheduled at different level ranges.
///
/// Note: Property names match `.convertFromSnakeCase` output for the JSON keys:
/// - `levels_1_6_days` → `levels16Days`
/// - `levels_7_24_days` → `levels724Days`
/// - `levels_25_40_days` → `levels2540Days`
struct TestSchedule: Codable, Sendable {
    let levels16Days: Int
    let levels724Days: Int
    let levels2540Days: Int
    let confirmationDays: TestConfirmationDays
}

/// Minimum days between confirming tests at different level ranges.
///
/// Note: Property names match `.convertFromSnakeCase` output:
/// - `levels_1_6` → `levels16`
/// - `levels_7_16` → `levels716`
/// - `levels_17_40` → `levels1740`
struct TestConfirmationDays: Codable, Sendable {
    let levels16: Int
    let levels716: Int
    let levels1740: Int
}

// MARK: - Missed Session Rules

/// How to handle missed training sessions.
struct MissedSessionRules: Codable, Sendable {
    let oneMissed: String
    let twoOrMoreInWeek: String
    let illnessOrTravelGapDays: IllnessGapDays
}

/// Which adaptive rule to apply based on the length of an illness/travel gap.
///
/// The JSON keys start with digits (`8_to_14`, `15_to_28`, `29_plus`),
/// which cannot be Swift property names. With `.convertFromSnakeCase`
/// active, the decoder sees these as `8To14`, `15To28`, `29Plus`.
/// We use a custom `init(from:)` with `StringCodingKey` to decode them.
struct IllnessGapDays: Codable, Sendable {
    /// Gap of 8–14 days → apply rule R08.
    let days8To14: String

    /// Gap of 15–28 days → apply rule R07.
    let days15To28: String

    /// Gap of 29+ days → apply rule R06.
    let days29Plus: String

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        // .convertFromSnakeCase converts "8_to_14" → "8To14", etc.
        days8To14 = try container.decode(String.self, forKey: StringCodingKey("8To14"))
        days15To28 = try container.decode(String.self, forKey: StringCodingKey("15To28"))
        days29Plus = try container.decode(String.self, forKey: StringCodingKey("29Plus"))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        try container.encode(days8To14, forKey: StringCodingKey("8_to_14"))
        try container.encode(days15To28, forKey: StringCodingKey("15_to_28"))
        try container.encode(days29Plus, forKey: StringCodingKey("29_plus"))
    }
}

// MARK: - Incline Ladder

/// Rules for the incline push-up ladder used by beginners (levels 1–4).
///
/// Source: pushup200_program.json — progression_rules.incline_ladder
/// Beginners start on an elevated surface and progressively lower it.
struct InclineLadder: Codable, Sendable {
    /// Available heights in centimeters, from highest to floor.
    let heightsCm: [Int]

    /// Human-readable rule for initial placement.
    let placementRule: String

    /// Criteria for lowering the surface one step.
    let lowerWhen: InclineLowerCriteria

    /// Rules for transitioning from incline work to floor work.
    let transitionToFloorRule: InclineToFloorRule
}

/// Criteria that must be met before lowering the incline surface.
struct InclineLowerCriteria: Codable, Sendable {
    let sets: Int
    let reps: Int
    let minRir: Int
    let consecutiveSessions: Int
}

/// Rule for when and how to transition from incline to floor push-ups.
struct InclineToFloorRule: Codable, Sendable {
    let id: String
    let conditions: [String]
    let then: String
    let floorWorkIntroducedWhen: String
}
