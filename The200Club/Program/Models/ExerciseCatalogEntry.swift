// ExerciseCatalogEntry.swift
// The200Club
//
// Exercise definitions from the program's exercise catalog.
// Source: pushup200_program.json — exercise_catalog
//
// The catalog defines every exercise used in the program, its category,
// purpose, and the level range where it appears.

import Foundation

/// An exercise in the program's exercise catalog.
struct ExerciseCatalogEntry: Codable, Sendable, Identifiable {
    /// Unique exercise identifier (e.g., "PU_STD", "PU_WEIGHTED").
    let id: String

    /// Human-readable exercise name.
    let name: String

    /// Exercise category (PRIMARY, VARIATION, ACCESSORY, etc.).
    let category: ExerciseCategory

    /// Why this exercise is in the program.
    let purpose: String

    /// First level where this exercise appears.
    let levelsFrom: Int

    /// Last level where this exercise appears.
    let levelsTo: Int

    /// Condition under which this exercise is removed (nil = never removed).
    let removeWhen: String?
}
