// SupportSession.swift
// The200Club
//
// Support session definitions (aerobic/lower body, mobility/pull).
// Source: pushup200_program.json — support_sessions
//
// Support sessions are optional non-push-up training days that
// complement the push-up program.

import Foundation

/// A support session definition (e.g., aerobic + lower body).
struct SupportSession: Codable, Sendable {
    let sessionId: String
    let type: String
    let items: [SupportSessionItem]
}

/// A single exercise within a support session.
struct SupportSessionItem: Codable, Sendable {
    let exerciseId: String
    let minutes: Int?
    let intensity: String?
    let sets: Int?
    let reps: Int?
    let rirTarget: Int?
    let optional: Bool?
}
