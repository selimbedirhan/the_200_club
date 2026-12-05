// RepCalculator.swift
// The200Club
//
// Pure functions for calculating concrete rep counts from session
// block prescriptions and the user's current max.
//
// Source of truth: pushup200_program.json — progression_rules.rep_rounding
// Formula: reps = clamp(floor(percent * current_max), min_reps, max_reps)
//
// All functions are static, pure, and independently testable.

import Foundation

/// Pure functions for materializing rep prescriptions into concrete numbers.
enum RepCalculator {

    // MARK: - Rep Calculation

    /// Calculates the concrete rep count for a session block.
    ///
    /// Three kinds of rep rules:
    /// - `.fixed`: Returns the fixed rep count directly.
    /// - `.percentOfMax`: `clamp(floor(percent × currentMax), minReps, maxReps)`
    /// - `.rirTerminated`: Returns a cap based on `capPercent × currentMax`
    ///   (actual reps are determined at runtime by the user stopping at target RIR).
    ///
    /// - Parameters:
    ///   - repRule: The rep prescription from the session block.
    ///   - currentMax: The user's current max.
    ///   - volumeOffsetPercent: Additional percentage from stagnation offset (default 0).
    /// - Returns: The target rep count, or nil for rir_terminated blocks
    ///   (which don't have a fixed target).
    static func calculateReps(
        for repRule: RepRule,
        currentMax: Int,
        volumeOffsetPercent: Double = 0
    ) -> Int? {
        switch repRule.kind {
        case .fixed:
            return repRule.reps

        case .percentOfMax:
            guard let percent = repRule.percent else { return repRule.reps }
            let effectivePercent = percent + volumeOffsetPercent
            let raw = Int(floor(effectivePercent * Double(currentMax)))
            let minReps = repRule.minReps ?? 1
            let maxReps = repRule.maxReps ?? Int.max
            return max(minReps, min(raw, maxReps))

        case .rirTerminated:
            // For RIR-terminated sets, we return the cap (maximum reps allowed).
            // The user stops when they reach target RIR; this is a safety ceiling.
            guard let capPercent = repRule.capPercent else { return nil }
            return Int(floor(capPercent * Double(currentMax)))
        }
    }

    // MARK: - Volume Multiplier

    /// Applies a volume multiplier to a set count.
    ///
    /// Formula: `max(1, roundHalfUp(sets × volumeMultiplier))`
    /// Sets can never go below 1.
    ///
    /// - Parameters:
    ///   - sets: Original set count.
    ///   - volumeMultiplier: Multiplier to apply (e.g., 0.7 for pre-test reduction).
    /// - Returns: Adjusted set count (≥ 1).
    static func adjustedSets(_ sets: Int, volumeMultiplier: Double) -> Int {
        guard volumeMultiplier != 1.0 else { return sets }
        let raw = Double(sets) * volumeMultiplier
        return max(1, Int(roundHalfUp(raw)))
    }

    /// Applies a volume multiplier to EMOM minutes.
    ///
    /// Formula: `max(2, roundHalfUp(minutes × volumeMultiplier))`
    /// EMOM sessions need at least 2 minutes to be meaningful.
    ///
    /// - Parameters:
    ///   - minutes: Original EMOM duration in minutes.
    ///   - volumeMultiplier: Multiplier to apply.
    /// - Returns: Adjusted EMOM duration (≥ 2 minutes).
    static func adjustedEMOMMinutes(_ minutes: Int, volumeMultiplier: Double) -> Int {
        guard volumeMultiplier != 1.0 else { return minutes }
        let raw = Double(minutes) * volumeMultiplier
        return max(2, Int(roundHalfUp(raw)))
    }

    // MARK: - Stagnation Offset

    /// Calculates the cumulative stagnation offset.
    ///
    /// When a user completes cycles with good compliance but doesn't set
    /// a new best, the percent prescriptions increase by 2% per cycle,
    /// capped at 6%.
    ///
    /// - Parameters:
    ///   - currentOffset: Current accumulated offset (0.0 to 0.06).
    ///   - completionRatio: Session completion ratio for the previous cycle.
    ///   - averageRPE: Average session RPE for the previous cycle.
    ///   - hasNewBest: Whether the user set a new best max this cycle.
    /// - Returns: Updated offset (0.0 to 0.06).
    static func updatedStagnationOffset(
        currentOffset: Double,
        completionRatio: Double,
        averageRPE: Double,
        hasNewBest: Bool
    ) -> Double {
        // Reset offset when a new best is achieved
        if hasNewBest { return 0 }

        // Only increase if training was consistent and not too hard
        guard completionRatio >= 0.9, averageRPE <= 7.5 else {
            return currentOffset
        }

        // Increase by 2%, capped at 6%
        return min(0.06, currentOffset + 0.02)
    }

    // MARK: - Helpers

    /// Rounds a value to the nearest integer using "round half up" rule.
    ///
    /// This matches the JSON specification: 2.5 → 3, 3.5 → 4.
    /// Swift's default `rounded()` uses "round half to even" (banker's rounding).
    private static func roundHalfUp(_ value: Double) -> Double {
        floor(value + 0.5)
    }
}
