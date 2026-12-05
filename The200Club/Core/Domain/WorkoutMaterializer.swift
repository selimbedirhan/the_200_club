// WorkoutMaterializer.swift
// The200Club
//
// Transforms a session template (SessionDefinition) into a concrete
// workout plan with actual rep counts, set counts, and rest periods
// based on the user's current max and applicable modifiers.
//
// This is the bridge between the program definition (what to do)
// and the workout execution (what the user actually sees).
//
// All functions are pure: (SessionDefinition, UserState) → WorkoutPlan.

import Foundation

// MARK: - Workout Plan (Output)

/// A concrete workout plan ready for execution.
///
/// Generated from a SessionDefinition by applying the user's current max,
/// volume multipliers, and adaptive modifiers.
struct WorkoutPlan: Sendable, Identifiable {
    let id: UUID
    let sessionId: String
    let sessionName: String
    let sessionType: SessionType
    let warmupId: String
    let targetRPERange: [Double]
    let isLight: Bool
    let blocks: [WorkoutBlock]
    let estimatedMinutes: Int?

    /// Program version used to generate this plan (for traceability).
    let programVersion: String
}

/// A concrete exercise block within a workout plan.
struct WorkoutBlock: Sendable, Identifiable {
    let id: UUID
    let exerciseId: String
    let role: BlockRole
    let setScheme: SetScheme

    /// Actual number of sets to perform (after volume multiplier).
    let sets: Int

    /// Target reps per set (nil for RIR-terminated blocks).
    let targetReps: Int?

    /// For RIR-terminated blocks: maximum reps (safety cap).
    let repCap: Int?

    /// Target reps in reserve.
    let rirTarget: Int

    /// Rest period in seconds between sets.
    let restSeconds: Int

    /// Tempo prescription.
    let tempo: BlockTempo

    /// Hold duration for isometric blocks.
    let holdSeconds: Int?

    /// EMOM configuration (adjusted minutes).
    let emom: MaterializedEMOM?

    /// Cluster configuration.
    let cluster: ClusterConfig?

    /// External load configuration.
    let load: LoadConfig?

    /// Human-readable description of the rep prescription.
    let repDescription: String
}

/// EMOM configuration with adjusted minutes.
struct MaterializedEMOM: Sendable {
    let minutes: Int
    let intervalSeconds: Int
}

// MARK: - Materializer Input

/// The user state needed to materialize a workout.
struct MaterializerInput: Sendable {
    let currentMax: Int
    let volumeMultiplier: Double
    let volumeOffsetPercent: Double
    let minRIROverride: Int?
    let programVersion: String
}

// MARK: - Materializer

/// Transforms session templates into concrete workout plans.
enum WorkoutMaterializer {

    /// Materializes a session definition into a concrete workout plan.
    ///
    /// - Parameters:
    ///   - session: The session template from the program definition.
    ///   - input: User state and modifiers to apply.
    /// - Returns: A concrete `WorkoutPlan` ready for execution.
    static func materialize(
        session: SessionDefinition,
        with input: MaterializerInput
    ) -> WorkoutPlan {
        let blocks = session.blocks.compactMap { block in
            materializeBlock(block, session: session, input: input)
        }

        return WorkoutPlan(
            id: UUID(),
            sessionId: session.sessionId,
            sessionName: session.name,
            sessionType: session.type,
            warmupId: session.warmupId,
            targetRPERange: session.targetRpeRange,
            isLight: session.isLight,
            blocks: blocks,
            estimatedMinutes: session.estimatedMinutes,
            programVersion: input.programVersion
        )
    }

    // MARK: - Block Materialization

    private static func materializeBlock(
        _ block: SessionBlock,
        session: SessionDefinition,
        input: MaterializerInput
    ) -> WorkoutBlock {
        // Calculate actual sets (apply volume multiplier)
        let effectiveMultiplier = effectiveVolumeMultiplier(
            for: block,
            session: session,
            baseMultiplier: input.volumeMultiplier
        )
        let actualSets = RepCalculator.adjustedSets(block.sets, volumeMultiplier: effectiveMultiplier)

        // Calculate actual reps
        let targetReps: Int?
        let repCap: Int?
        switch block.reps.kind {
        case .fixed:
            targetReps = block.reps.reps
            repCap = nil

        case .percentOfMax:
            targetReps = RepCalculator.calculateReps(
                for: block.reps,
                currentMax: input.currentMax,
                volumeOffsetPercent: input.volumeOffsetPercent
            )
            repCap = nil

        case .rirTerminated:
            targetReps = nil
            repCap = RepCalculator.calculateReps(
                for: block.reps,
                currentMax: input.currentMax
            )
        }

        // Apply min RIR override (from deload/reduced volume)
        let effectiveRIR = max(block.rirTarget, input.minRIROverride ?? 0)

        // Materialize EMOM if present
        let materializedEMOM: MaterializedEMOM?
        if let emomConfig = block.emom {
            let adjustedMinutes = RepCalculator.adjustedEMOMMinutes(
                emomConfig.minutes,
                volumeMultiplier: effectiveMultiplier
            )
            materializedEMOM = MaterializedEMOM(
                minutes: adjustedMinutes,
                intervalSeconds: emomConfig.intervalSeconds
            )
        } else {
            materializedEMOM = nil
        }

        // Build rep description
        let repDescription = buildRepDescription(
            block: block,
            targetReps: targetReps,
            repCap: repCap,
            sets: actualSets,
            emom: materializedEMOM
        )

        return WorkoutBlock(
            id: UUID(),
            exerciseId: block.exerciseId,
            role: block.role,
            setScheme: block.setScheme,
            sets: actualSets,
            targetReps: targetReps,
            repCap: repCap,
            rirTarget: effectiveRIR,
            restSeconds: block.restSeconds,
            tempo: block.tempo,
            holdSeconds: block.holdSeconds,
            emom: materializedEMOM,
            cluster: block.cluster,
            load: block.load,
            repDescription: repDescription
        )
    }

    // MARK: - Volume Multiplier Logic

    /// Determines the effective volume multiplier for a block.
    ///
    /// Rules from progression_rules.volume_multiplier_rule:
    /// - Cluster count is unchanged by volume multiplier
    /// - Weighted load is unchanged by volume multiplier
    /// - Light sessions are unaffected by deload multipliers above 1.0
    private static func effectiveVolumeMultiplier(
        for block: SessionBlock,
        session: SessionDefinition,
        baseMultiplier: Double
    ) -> Double {
        // Light sessions are not affected by deload multipliers > 1.0
        if session.isLight && baseMultiplier > 1.0 {
            return 1.0
        }

        // Cluster count and load are unchanged, but sets can still be modified
        return baseMultiplier
    }

    // MARK: - Rep Description

    private static func buildRepDescription(
        block: SessionBlock,
        targetReps: Int?,
        repCap: Int?,
        sets: Int,
        emom: MaterializedEMOM?
    ) -> String {
        if let emom = emom, let reps = targetReps {
            return "\(emom.minutes) min EMOM: \(reps) reps every \(emom.intervalSeconds)s"
        }

        if block.setScheme == .isometric, let hold = block.holdSeconds {
            return "\(sets) × \(hold)s hold"
        }

        if let cluster = block.cluster, let reps = targetReps {
            return "\(sets) × \(reps) reps (\(cluster.clustersPerSet) clusters)"
        }

        if let reps = targetReps {
            return "\(sets) × \(reps) reps"
        }

        if let cap = repCap {
            return "\(sets) × max reps (cap \(cap), RIR \(block.rirTarget))"
        }

        return "\(sets) sets"
    }
}
