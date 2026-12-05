// ProgramDefinition.swift
// The200Club
//
// Top-level program definition decoded from the bundled JSON.
// This is the root Codable model that contains all program data.
//
// Source: pushup200_program.json (schema version 1.0.0)
// The JSON is the source of truth. This model is a faithful 1:1 mapping.

import Foundation

/// The complete training program definition.
///
/// Decoded from the bundled program JSON file. This struct and all its
/// nested types are immutable value types — they represent the program
/// *definition*, not the user's current state.
struct ProgramDefinition: Codable, Sendable {

    // MARK: - Metadata

    let schemaVersion: String
    let programId: String
    let version: String
    let generatedOn: String
    let goal: String
    let units: ProgramUnits
    let levelCount: Int
    let milestones: [Int]
    let optimizationPrinciple: String

    // MARK: - Evidence

    let evidenceStrengthByDecision: [EvidenceEntry]

    // MARK: - Structure

    let phases: [ProgramPhase]
    let progressionRules: ProgressionRules
    let strictPushupStandard: StrictPushupStandard
    let testingProtocol: TestingProtocols
    let safetyRules: SafetyRules
    let adaptiveAlgorithm: AdaptiveAlgorithm
    let restPolicy: [RestPolicyEntry]
    let warmups: [WarmupDefinition]
    let supportSessions: [SupportSession]
    let exerciseCatalog: [ExerciseCatalogEntry]
    let excludedVariations: [ExcludedVariation]
    let levels: [ProgramLevel]
}

// MARK: - Simple Nested Types

/// Unit definitions used throughout the program.
struct ProgramUnits: Codable, Sendable {
    let reps: String
    let time: String
    let load: String
    let height: String
    let scores: String
}

/// An evidence rating for a training decision.
struct EvidenceEntry: Codable, Sendable {
    let decision: String
    let strength: String
}

/// A variation that is explicitly excluded from the program, with rationale.
struct ExcludedVariation: Codable, Sendable {
    let id: String
    let reason: String
}
