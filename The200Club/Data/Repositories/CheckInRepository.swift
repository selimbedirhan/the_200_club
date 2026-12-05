// CheckInRepository.swift
// The200Club
//
// Repository for daily check-in operations.

import Foundation
import SwiftData

/// Repository for check-in log operations.
@MainActor
final class CheckInRepository {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Create

    /// Saves a check-in to the log.
    func save(_ checkIn: CheckInLog) {
        modelContext.insert(checkIn)
    }

    // MARK: - Fetch

    /// Returns the most recent check-in.
    func fetchMostRecent() -> CheckInLog? {
        var descriptor = FetchDescriptor<CheckInLog>(
            sortBy: [SortDescriptor(\.checkedInAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    /// Returns check-ins for today.
    func fetchToday(calendar: Calendar = .autoupdatingCurrent) -> [CheckInLog] {
        let startOfDay = calendar.startOfDay(for: Date())
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            return []
        }
        let predicate = #Predicate<CheckInLog> {
            $0.checkedInAt >= startOfDay && $0.checkedInAt < endOfDay
        }
        let descriptor = FetchDescriptor<CheckInLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.checkedInAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Returns check-ins from the last N days.
    func fetchLastNDays(_ days: Int) -> [CheckInLog] {
        guard let startDate = Calendar.current.date(
            byAdding: .day, value: -days, to: Date()
        ) else { return [] }
        let predicate = #Predicate<CheckInLog> {
            $0.checkedInAt >= startDate
        }
        let descriptor = FetchDescriptor<CheckInLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.checkedInAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Whether the user has checked in today.
    func hasCheckedInToday(calendar: Calendar = .autoupdatingCurrent) -> Bool {
        !fetchToday(calendar: calendar).isEmpty
    }

    // MARK: - Derived Values

    /// Returns the average sleep hours over the last 7 days.
    func averageSleepLast7Days() -> Double {
        let recent = fetchLastNDays(7)
        guard !recent.isEmpty else { return 7.0 } // Default assumption
        return recent.map(\.sleepHours).reduce(0, +) / Double(recent.count)
    }

    /// Returns the number of consecutive days with low recovery score (≤ 4).
    func consecutiveLowRecoveryDays() -> Int {
        let recent = fetchLastNDays(14)
        let sorted = recent.sorted { $0.checkedInAt > $1.checkedInAt }
        var count = 0
        for checkIn in sorted {
            if checkIn.recoveryScore <= 4 {
                count += 1
            } else {
                break
            }
        }
        return count
    }

    /// Returns the number of days with pain ≥ 4 in the last 14 days.
    func painDaysGE4Last14Days() -> Int {
        let recent = fetchLastNDays(14)
        return recent.filter { $0.painScore >= 4 }.count
    }

    /// Returns the number of consecutive sessions with pain 3–4.
    func consecutivePain3To4Sessions() -> Int {
        let recent = fetchLastNDays(14)
        let sorted = recent.sorted { $0.checkedInAt > $1.checkedInAt }
        var count = 0
        for checkIn in sorted {
            if checkIn.painScore >= 3 && checkIn.painScore <= 4 {
                count += 1
            } else {
                break
            }
        }
        return count
    }
}
