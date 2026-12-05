// TestResultRepository.swift
// The200Club
//
// Repository for test result operations.
// Provides query methods for test history, confirmed max calculation,
// and advancement/regression evaluation.

import Foundation
import SwiftData

/// Repository for test result operations.
@MainActor
final class TestResultRepository {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Create

    /// Saves a test result to the log.
    func save(_ result: TestResultLog) {
        modelContext.insert(result)
    }

    // MARK: - Fetch

    /// Returns all test results, most recent first.
    func fetchAll() -> [TestResultLog] {
        let descriptor = FetchDescriptor<TestResultLog>(
            sortBy: [SortDescriptor(\.testedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns only valid test results, most recent first.
    func fetchValid() -> [TestResultLog] {
        let predicate = #Predicate<TestResultLog> { $0.isValid }
        let descriptor = FetchDescriptor<TestResultLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.testedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns the most recent N valid test results.
    func fetchRecentValid(_ count: Int) -> [TestResultLog] {
        let predicate = #Predicate<TestResultLog> { $0.isValid }
        var descriptor = FetchDescriptor<TestResultLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.testedAt, order: .reverse)]
        )
        descriptor.fetchLimit = count
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns the most recent valid test result.
    func fetchMostRecentValid() -> TestResultLog? {
        fetchRecentValid(1).first
    }

    /// Returns test results of a specific type.
    func fetch(type: TestType) -> [TestResultLog] {
        let typeRaw = type.rawValue
        let predicate = #Predicate<TestResultLog> {
            $0.testType == typeRaw
        }
        let descriptor = FetchDescriptor<TestResultLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.testedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    // MARK: - Derived Values

    /// Returns the latest two valid test scores (chronological order).
    ///
    /// Used by the adaptive engine for confirmed max calculation
    /// and advancement evaluation.
    func latestTwoValidScores() -> [Int] {
        let results = fetchRecentValid(2)
        // Reverse to get chronological order (oldest first)
        return results.reversed().map(\.score)
    }

    /// Returns the number of days between the latest two valid tests.
    func daysBetweenLatestTwoTests() -> Int? {
        let results = fetchRecentValid(2)
        guard results.count >= 2 else { return nil }
        let recent = results[0].testedAt
        let previous = results[1].testedAt
        return Calendar.current.dateComponents([.day], from: previous, to: recent).day
    }

    /// Returns the best score ever achieved.
    func bestScore() -> Int {
        fetchValid().map(\.score).max() ?? 0
    }

    /// Returns the most recent valid score.
    func currentMax() -> Int {
        fetchMostRecentValid()?.score ?? 0
    }

    /// Returns the previous max (second most recent valid test).
    func previousMax() -> Int {
        let results = fetchRecentValid(2)
        guard results.count >= 2 else { return results.first?.score ?? 0 }
        return results[1].score
    }

    /// Returns the total number of tests taken.
    func totalCount() -> Int {
        let descriptor = FetchDescriptor<TestResultLog>()
        return (try? modelContext.fetchCount(descriptor)) ?? 0
    }

    /// Converts all results to lightweight records for domain calculators.
    func toTestRecords() -> [TestRecord] {
        fetchAll().map { $0.toTestRecord() }
    }
}
