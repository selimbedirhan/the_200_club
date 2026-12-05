// SessionDefinition.swift
// The200Club
//
// Session and block definitions within a program level.
// Source: pushup200_program.json — levels[].sessions[]
//
// A session is a single training event (e.g., "Strength-reserve and control").
// It contains ordered blocks, each prescribing an exercise with specific
// sets, reps, rest, tempo, and optional modifiers.

import Foundation

/// A training session definition within a program level.
///
/// Sessions are templates — they define *what* to do. The domain engine
/// materializes them into concrete workouts by applying the user's
/// current max, volume multipliers, and adaptive modifiers.
struct SessionDefinition: Codable, Sendable, Identifiable {
    var id: String { sessionId }

    /// Unique session identifier (e.g., "L13_S", "L13_V").
    let sessionId: String

    /// Human-readable session name.
    let name: String

    /// Session type (STRENGTH, VOLUME, ENDURANCE, etc.).
    let type: SessionType

    /// Brief description of the session's intent.
    let intent: String

    /// Which warmup routine to use before this session.
    let warmupId: String

    /// Target RPE range for this session [min, max].
    let targetRpeRange: [Double]

    /// Whether this is a light/technique session.
    let isLight: Bool

    /// Whether sets should be taken to failure.
    let failurePolicy: FailurePolicy

    /// Reference to a test protocol (non-nil only for TEST sessions).
    let testProtocolRef: String?

    /// Ordered list of exercise blocks in this session.
    let blocks: [SessionBlock]

    /// Estimated session duration in minutes (nil for test sessions).
    let estimatedMinutes: Int?

    /// Example rep counts at the middle of the level's max range.
    let exampleRepsAtRangeMid: [Int]
}

/// A single exercise block within a session.
///
/// Each block prescribes one exercise with its set/rep scheme, rest
/// periods, tempo, and optional modifiers (cluster, EMOM, load, etc.).
struct SessionBlock: Codable, Sendable {
    /// Exercise identifier from the exercise catalog.
    let exerciseId: String

    /// Role of this block within the session (MAIN or ACCESSORY).
    let role: BlockRole

    /// How sets are organized (STRAIGHT, CLUSTER, EMOM, etc.).
    let setScheme: SetScheme

    /// Number of sets.
    let sets: Int

    /// How the rep count is determined.
    let reps: RepRule

    /// Target reps in reserve for this block.
    let rirTarget: Int

    /// Rest period in seconds between sets.
    let restSeconds: Int

    /// Tempo prescription for each rep.
    let tempo: BlockTempo

    /// Cluster set configuration (non-nil only for CLUSTER scheme).
    let cluster: ClusterConfig?

    /// EMOM configuration (non-nil only for EMOM scheme).
    let emom: EMOMConfig?

    /// Hold duration in seconds (non-nil only for ISOMETRIC scheme).
    let holdSeconds: Int?

    /// External load configuration (non-nil only for weighted exercises).
    let load: LoadConfig?

    /// Which weeks within a cycle this block is active (nil = all weeks).
    /// Example: [1] means only active in the first week of the cycle.
    let cycleWeeks: [Int]?

    /// Variation parameter (e.g., incline height).
    let variationParam: VariationParam?
}

// MARK: - Rep Rule

/// Rule for determining the number of reps in a set.
///
/// Source: pushup200_program.json — levels[].sessions[].blocks[].reps
///
/// Three kinds:
/// - `fixed`: a constant rep count
/// - `percent_of_max`: reps = clamp(floor(percent × current_max), min, max)
/// - `rir_terminated`: go until target RIR, capped at floor(cap_percent × current_max)
struct RepRule: Codable, Sendable {
    /// How the rep count is determined.
    let kind: RepRuleKind

    /// Fixed rep count (used when kind == .fixed).
    let reps: Int?

    /// Percentage of current_max (used when kind == .percentOfMax).
    let percent: Double?

    /// What the percentage is based on (always "current_max" when present).
    let basis: String?

    /// Rounding rule (always "floor" when present).
    let rounding: String?

    /// Minimum reps after calculation (clamp lower bound).
    let minReps: Int?

    /// Maximum reps after calculation (clamp upper bound).
    let maxReps: Int?

    /// Target RIR for rir_terminated blocks.
    let targetRir: Int?

    /// Maximum percentage of current_max for rir_terminated blocks.
    let capPercent: Double?
}

// MARK: - Tempo

/// Tempo prescription for an exercise block.
///
/// Three modes:
/// - NATURAL: no specific tempo control
/// - CONTROLLED: explicit phase durations (down_s, bottom_s, up_s, top_s)
/// - CADENCE: a target seconds_per_rep (used for paced/long sets)
struct BlockTempo: Codable, Sendable {
    let mode: TempoMode

    /// Seconds for the lowering phase (CONTROLLED only).
    let downS: Int?

    /// Seconds at the bottom position (CONTROLLED only).
    let bottomS: Int?

    /// Seconds for the pushing phase (CONTROLLED only).
    let upS: Int?

    /// Seconds at the top position (CONTROLLED only).
    let topS: Int?

    /// Target seconds per rep (CADENCE only).
    let secondsPerRep: Double?
}

// MARK: - Optional Block Configurations

/// Configuration for cluster sets (intra-set rest periods).
struct ClusterConfig: Codable, Sendable {
    /// Number of mini-sets (clusters) within one set.
    let clustersPerSet: Int

    /// Rest in seconds between clusters within a set.
    let intraRestSeconds: Int
}

/// Configuration for EMOM (Every Minute On the Minute) blocks.
struct EMOMConfig: Codable, Sendable {
    /// Total duration of the EMOM in minutes.
    let minutes: Int

    /// Interval in seconds between each work bout (always 60).
    let intervalSeconds: Int
}

/// Configuration for external load (weighted push-ups).
///
/// Source: pushup200_program.json — levels[].sessions[].blocks[].load
/// Load progresses from start_percent_bw by step_percent_bw up to
/// max_percent_bw based on performance criteria.
struct LoadConfig: Codable, Sendable {
    let type: LoadType
    let startPercentBw: Double
    let stepPercentBw: Double
    let maxPercentBw: Double
    let increaseWhen: LoadIncreaseCriteria
    let decreaseWhen: LoadDecreaseCriteria
}

/// Criteria for increasing the weighted load.
struct LoadIncreaseCriteria: Codable, Sendable {
    let consecutiveSessions: Int
    let allSetsCompleted: Bool
    let minLoggedRir: Int
}

/// Criteria for decreasing the weighted load.
struct LoadDecreaseCriteria: Codable, Sendable {
    let anySetBelowPrescribedReps: Bool
}

/// Variation-specific parameter (currently only incline height).
struct VariationParam: Codable, Sendable {
    /// Incline height in cm, or a string like "FROM_PLACEMENT" / "LOWEST_ACHIEVED".
    let inclineHeightCm: String
}
