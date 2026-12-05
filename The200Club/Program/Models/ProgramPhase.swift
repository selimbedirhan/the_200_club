// ProgramPhase.swift
// The200Club
//
// Training phase definition (P1–P6).
// Source: pushup200_program.json — phases[]

import Foundation

/// One of six training phases that group levels by physiological objective.
///
/// Phases define the high-level intent of training at different stages
/// of the progression from 0 to 200 push-ups.
struct ProgramPhase: Codable, Sendable {

    /// Phase identifier (e.g., "P1_FOUNDATION").
    let id: PhaseID

    /// First level in this phase (inclusive).
    let levelsFrom: Int

    /// Last level in this phase (inclusive).
    let levelsTo: Int

    /// Human-readable description of the phase's training objective.
    let objective: String
}
