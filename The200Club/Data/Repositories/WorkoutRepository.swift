// WorkoutRepository.swift
// The200Club
//
// Repository for workout log operations.
// Provides query methods for workout history, statistics input,
// and calendar data.

import Foundation
import SwiftData

/// Repository for workout log operations.
@MainActor
final class WorkoutRepository {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Create

    /// Saves a completed workout to the log.
    func save(_ log: WorkoutLog) {
        modelContext.insert(log)
    }

    // MARK: - Fetch

    /// Returns all workout logs, most recent first.
    func fetchAll() -> [WorkoutLog] {
        let descriptor = FetchDescriptor<WorkoutLog>(
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns workout logs within a date range.
    func fetch(from startDate: Date, to endDate: Date) -> [WorkoutLog] {
        let predicate = #Predicate<WorkoutLog> {
            $0.completedAt >= startDate && $0.completedAt <= endDate
        }
        let descriptor = FetchDescriptor<WorkoutLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns the most recent N workout logs.
    func fetchRecent(_ count: Int) -> [WorkoutLog] {
        var descriptor = FetchDescriptor<WorkoutLog>(
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        descriptor.fetchLimit = count
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns workouts completed in the last N days.
    func fetchLastNDays(_ days: Int) -> [WorkoutLog] {
        guard let startDate = Calendar.current.date(
            byAdding: .day, value: -days, to: Date()
        ) else { return [] }
        return fetch(from: startDate, to: Date())
    }

    /// Returns the total number of completed workouts.
    func totalCount() -> Int {
        let descriptor = FetchDescriptor<WorkoutLog>()
        return (try? modelContext.fetchCount(descriptor)) ?? 0
    }

    /// Returns the most recent workout log.
    func fetchMostRecent() -> WorkoutLog? {
        fetchRecent(1).first
    }

    /// Returns all workout dates (for streak calculation).
    func fetchAllDates() -> [Date] {
        fetchAll().map(\.completedAt)
    }

    /// Returns workouts for a specific session type.
    func fetch(sessionType: String) -> [WorkoutLog] {
        let predicate = #Predicate<WorkoutLog> {
            $0.sessionType == sessionType
        }
        let descriptor = FetchDescriptor<WorkoutLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    // MARK: - Aggregation

    /// Returns the number of completed sessions in the current cycle/period.
    func completedSessionCount(since date: Date) -> Int {
        let predicate = #Predicate<WorkoutLog> {
            $0.completedAt >= date
        }
        let descriptor = FetchDescriptor<WorkoutLog>(predicate: predicate)
        return (try? modelContext.fetchCount(descriptor)) ?? 0
    }

    /// Returns the average RPE across recent sessions.
    func averageRPE(lastN count: Int) -> Double? {
        let recent = fetchRecent(count)
        let rpes = recent.compactMap(\.sessionRPE)
        guard !rpes.isEmpty else { return nil }
        return rpes.reduce(0, +) / Double(rpes.count)
    }

    /// Converts all logs to lightweight records for domain calculators.
    func toWorkoutRecords() -> [WorkoutRecord] {
        fetchAll().map { $0.toWorkoutRecord() }
    }
}
