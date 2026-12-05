// StrictPushupStandard.swift
// The200Club
//
// The strict push-up standard used for all testing and form evaluation.
// Source: pushup200_program.json — strict_pushup_standard

import Foundation

/// Complete definition of what constitutes a valid strict push-up.
///
/// This standard is referenced by all test protocols and defines the
/// form requirements, rep validity criteria, and test termination conditions.
struct StrictPushupStandard: Codable, Sendable {
    let standardId: String
    let startPosition: StartPosition
    let alignment: Alignment
    let depth: Depth
    let lockout: Lockout
    let tempo: TempoStandard
    let restInTopPosition: RestInPosition
    let restOnKnees: RestAllowed
    let restInBottomPosition: RestAllowed
    let partialRepsCount: Bool
    let deterioratingFormRepsCount: Bool
    let invalidRepCauses: [String]
    let testEndConditions: [String]
}

/// Requirements for the starting position of a push-up.
struct StartPosition: Codable, Sendable {
    let hands: String
    let feet: String
    let contactPointsAllowed: [String]
}

/// Body alignment requirements during a push-up.
struct Alignment: Codable, Sendable {
    let line: String
    let maxHipSagOrPikeCm: Int
    let headNeck: String
}

/// Depth requirement for the bottom of the push-up.
struct Depth: Codable, Sendable {
    let depthMarkerThicknessCm: Double
    let requirement: String
    let alternativeWhenNoMarker: String
}

/// Lockout requirement at the top of the push-up.
struct Lockout: Codable, Sendable {
    let elbowExtensionDegreesMin: Int
    let requirement: String
}

/// Tempo requirements for a valid rep.
struct TempoStandard: Codable, Sendable {
    let minRepDurationSeconds: Double
    let bounceAllowed: Bool
    let maxBottomPauseSeconds: Double
}

/// Rules for resting in a specific position (top or bottom).
struct RestInPosition: Codable, Sendable {
    let allowed: Bool
    let maxSinglePauseSeconds: Double?
    let maxTotalPauseSeconds: Int?
    let position: String?
}

/// Simple flag for whether resting in a position is allowed.
struct RestAllowed: Codable, Sendable {
    let allowed: Bool
}
