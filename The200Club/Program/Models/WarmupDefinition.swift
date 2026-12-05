// WarmupDefinition.swift
// The200Club
//
// Warmup definitions (WU_FOUNDATION, WU_STANDARD, WU_ADVANCED).
// Source: pushup200_program.json — warmups
//
// Each warmup is a sequence of exercises performed before a session
// or test, taking 6–10 minutes.

import Foundation

/// A warmup routine definition.
struct WarmupDefinition: Codable, Sendable {
    /// Warmup identifier (e.g., "WU_FOUNDATION").
    let id: String

    /// Approximate duration in minutes.
    let minutes: Int

    /// Ordered list of warmup exercises.
    let items: [WarmupItem]
}

/// A single exercise within a warmup routine.
///
/// Different warmup exercises use different fields (some have duration,
/// some have reps, some have sets). All fields that might be absent
/// are optional.
/// All properties match `.convertFromSnakeCase` output — no custom CodingKeys needed.
struct WarmupItem: Codable, Sendable {
    let exercise: String?
    let exerciseId: String?
    let durationSeconds: Int?
    let reps: Int?
    let repsEachSide: Int?
    let sets: Int?
    let holdSeconds: Int?

    // Ramp set fields (used for the last item in some warmups)
    let percentOfCurrentMax: Double?
    let percentsOfCurrentMax: [Double]?
    let minReps: Int?
    let maxReps: Int?
    let rirMin: Int?
    let restSeconds: Int?
}
