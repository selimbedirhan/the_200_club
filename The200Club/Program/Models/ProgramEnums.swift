// ProgramEnums.swift
// The200Club
//
// String-backed enums for all categorical values in the program JSON.
// Each enum maps to its exact JSON string representation.

import Foundation

// MARK: - Session & Block Enums

/// The type of training session.
/// Source: pushup200_program.json — levels[].sessions[].type
enum SessionType: String, Codable, Sendable {
    case strength = "STRENGTH"
    case volume = "VOLUME"
    case endurance = "ENDURANCE"
    case specificity = "SPECIFICITY"
    case technique = "TECHNIQUE"
    case test = "TEST"
}

/// How sets within a block are organized.
/// Source: pushup200_program.json — levels[].sessions[].blocks[].set_scheme
enum SetScheme: String, Codable, Sendable {
    case straight = "STRAIGHT"
    case cluster = "CLUSTER"
    case emom = "EMOM"
    case paced = "PACED"
    case longSet = "LONG_SET"
    case isometric = "ISOMETRIC"
}

/// How the rep count for a block is determined.
/// Source: pushup200_program.json — levels[].sessions[].blocks[].reps.kind
enum RepRuleKind: String, Codable, Sendable {
    case fixed
    case percentOfMax = "percent_of_max"
    case rirTerminated = "rir_terminated"
}

/// The tempo mode for an exercise block.
/// Source: pushup200_program.json — levels[].sessions[].blocks[].tempo.mode
enum TempoMode: String, Codable, Sendable {
    case natural = "NATURAL"
    case controlled = "CONTROLLED"
    case cadence = "CADENCE"
}

/// The role of a block within a session.
/// Source: pushup200_program.json — levels[].sessions[].blocks[].role
enum BlockRole: String, Codable, Sendable {
    case main = "MAIN"
    case accessory = "ACCESSORY"
}

/// Policy for whether a session should be taken to failure.
/// Source: pushup200_program.json — levels[].sessions[].failure_policy
enum FailurePolicy: String, Codable, Sendable {
    case noFailure = "NO_FAILURE"
    case testToValidFailure = "TEST_TO_VALID_FAILURE"
}

// MARK: - Phase

/// Training phase identifier.
/// Source: pushup200_program.json — phases[].id
enum PhaseID: String, Codable, Sendable {
    case foundation = "P1_FOUNDATION"
    case baseEndurance = "P2_BASE_ENDURANCE"
    case strengthEndurance = "P3_STRENGTH_ENDURANCE"
    case fatigueResistance = "P4_FATIGUE_RESISTANCE"
    case specificity = "P5_SPECIFICITY"
    case peakAndTaper = "P6_PEAK_AND_TAPER"
}

// MARK: - Adaptive Algorithm

/// Output decisions from the adaptive algorithm.
/// Source: pushup200_program.json — adaptive_algorithm.outputs
enum AdaptiveDecision: String, Codable, Sendable {
    case advance = "ADVANCE"
    case stay = "STAY"
    case repeatWeek = "REPEAT_WEEK"
    case reduceVolume = "REDUCE_VOLUME"
    case deload = "DELOAD"
    case stopAndSeekMedicalEvaluation = "STOP_AND_SEEK_MEDICAL_EVALUATION"
}

// MARK: - Exercise Category

/// Category of an exercise in the catalog.
/// Source: pushup200_program.json — exercise_catalog[].category
enum ExerciseCategory: String, Codable, Sendable {
    case primary = "PRIMARY"
    case regression = "REGRESSION"
    case variation = "VARIATION"
    case accessory = "ACCESSORY"
    case support = "SUPPORT"
    case optional = "OPTIONAL"
}

// MARK: - Load Type

/// Type of external load applied to an exercise.
/// Source: pushup200_program.json — levels[].sessions[].blocks[].load.type
enum LoadType: String, Codable, Sendable {
    case percentBodyweight = "PERCENT_BODYWEIGHT"
}

// MARK: - Week Template Type

/// Identifies which week template to use within a cycle.
enum WeekTemplateType: String, Codable, Sendable {
    case buildWeek = "build_week"
    case buildWeekB = "build_week_b"
    case testWeek = "test_week"
}
