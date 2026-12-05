// LevelChangeRepository.swift
// The200Club
//
// Repository for level change history.

import Foundation
import SwiftData

/// Repository for level change log operations.
@MainActor
final class LevelChangeRepository {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Create

    /// Saves a level change to the log.
    func save(_ change: LevelChangeLog) {
        modelContext.insert(change)
    }

    // MARK: - Fetch

    /// Returns all level changes, most recent first.
    func fetchAll() -> [LevelChangeLog] {
        let descriptor = FetchDescriptor<LevelChangeLog>(
            sortBy: [SortDescriptor(\.changedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns the most recent level change.
    func fetchMostRecent() -> LevelChangeLog? {
        var descriptor = FetchDescriptor<LevelChangeLog>(
            sortBy: [SortDescriptor(\.changedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    /// Returns level changes of a specific type.
    func fetch(reason: LevelChangeReason) -> [LevelChangeLog] {
        let reasonRaw = reason.rawValue
        let predicate = #Predicate<LevelChangeLog> {
            $0.reason == reasonRaw
        }
        let descriptor = FetchDescriptor<LevelChangeLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.changedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns the total number of advancements.
    func advancementCount() -> Int {
        fetch(reason: .advancement).count
    }

    /// Returns the highest level ever reached.
    func highestLevelReached() -> Int {
        fetchAll().map(\.toLevel).max() ?? 1
    }
}
