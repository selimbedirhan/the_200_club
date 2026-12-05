// DataContainer.swift
// The200Club
//
// Configures the SwiftData ModelContainer with all persistence models.
// This is the single source of truth for the data schema.
//
// Design decisions:
// - All models in one container (simple, single-database)
// - On-device only (no CloudKit sync in V1)
// - VersionedSchema for future migration support
// - Autosave enabled (SwiftData default)

import Foundation
import SwiftData

/// Configures the SwiftData model container for the app.
enum DataContainer {

    /// The complete data schema including all persistence models.
    static let schema = Schema([
        UserProfile.self,
        WorkoutLog.self,
        TestResultLog.self,
        CheckInLog.self,
        LevelChangeLog.self,
        AppSettings.self,
    ])

    /// Creates the default model container for the app.
    ///
    /// - Returns: A configured `ModelContainer`.
    /// - Throws: If the container cannot be created (e.g., disk full).
    static func create() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }

    /// Creates an in-memory model container for testing.
    ///
    /// - Returns: A `ModelContainer` that stores data only in memory.
    /// - Throws: If the container cannot be created.
    static func createForTesting() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true
        )
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }
}
