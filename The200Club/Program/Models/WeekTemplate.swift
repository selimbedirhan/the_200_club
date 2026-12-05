// WeekTemplate.swift
// The200Club
//
// Week template definitions for training cycles.
// Source: pushup200_program.json — levels[].week_templates
//
// Each level has a build_week (normal training), an optional build_week_b
// (alternating pattern at levels 25+), and a test_week (reduced volume
// leading into a test day).

import Foundation

/// Container for the week templates available at a given level.
struct WeekTemplates: Codable, Sendable {
    /// Standard training week.
    let buildWeek: WeekTemplate

    /// Alternating training week (levels 25–40 only; nil for levels 1–24).
    let buildWeekB: WeekTemplate?

    /// Week leading into a test day (reduced volume).
    let testWeek: WeekTemplate
}

/// A single week template defining which sessions occur on which days.
struct WeekTemplate: Codable, Sendable {
    /// Sessions scheduled for specific days within the week.
    let days: [DayEntry]

    /// Days of the week designated as rest days (1 = Monday equivalent).
    let restDays: [Int]
}

/// A session scheduled on a specific day within a week template.
struct DayEntry: Codable, Sendable {
    /// Day number within the week (1–7).
    let day: Int

    /// Reference to the session definition by ID.
    let sessionId: String

    /// Volume multiplier applied to this session (e.g., 0.7 for pre-test reduction).
    let volumeMultiplier: Double

    /// Whether this session is optional (support sessions are optional).
    let optional: Bool
}
