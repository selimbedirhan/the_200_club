// StreakCalculator.swift
// The200Club
//
// Pure functions for calculating training streaks.
//
// A streak counts consecutive weeks where the user completed at least
// one training session. Missing an entire week breaks the streak.
// Individual missed sessions within a week do NOT break the streak.
//
// All functions are pure and independently testable.

import Foundation

/// Pure functions for calculating training streaks.
enum StreakCalculator {

    /// Represents a training streak.
    struct Streak: Sendable, Equatable {
        /// Number of consecutive weeks with at least one session.
        let weeks: Int

        /// Start date of the current streak.
        let startDate: Date?

        /// Whether the streak is still active (not broken).
        let isActive: Bool

        static let zero = Streak(weeks: 0, startDate: nil, isActive: false)
    }

    /// Calculates the current training streak from workout dates.
    ///
    /// - Parameters:
    ///   - workoutDates: Dates when workouts were completed, in any order.
    ///   - today: The current date (for determining if streak is active).
    ///   - calendar: Calendar to use for week calculations.
    /// - Returns: The current streak information.
    static func currentStreak(
        workoutDates: [Date],
        today: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> Streak {
        guard !workoutDates.isEmpty else { return .zero }

        // Get unique workout weeks (year + week number)
        let workoutWeeks = uniqueWeeks(from: workoutDates, calendar: calendar)
        guard !workoutWeeks.isEmpty else { return .zero }

        let currentWeek = weekIdentifier(for: today, calendar: calendar)

        // Sort weeks in descending order (most recent first)
        let sortedWeeks = workoutWeeks.sorted { $0 > $1 }

        // Check if the most recent workout week is current or last week
        guard let mostRecent = sortedWeeks.first else { return .zero }

        let isCurrentWeek = mostRecent == currentWeek
        let previousWeek = weekBefore(currentWeek, calendar: calendar)
        let isLastWeek = mostRecent == previousWeek

        // Streak is active if there's a workout this week or last week
        guard isCurrentWeek || isLastWeek else {
            return .zero
        }

        // Count consecutive weeks going backwards
        var consecutiveCount = 1
        var checkWeek = mostRecent

        for week in sortedWeeks.dropFirst() {
            let expected = weekBefore(checkWeek, calendar: calendar)
            if week == expected {
                consecutiveCount += 1
                checkWeek = week
            } else if week < expected {
                break
            }
            // Skip duplicates (same week)
        }

        // Find the start date of the streak
        let streakStartWeek = checkWeek
        let startDate = workoutDates
            .filter { weekIdentifier(for: $0, calendar: calendar) == streakStartWeek }
            .min()

        return Streak(
            weeks: consecutiveCount,
            startDate: startDate,
            isActive: isCurrentWeek
        )
    }

    /// Calculates the longest streak ever achieved.
    ///
    /// - Parameters:
    ///   - workoutDates: All workout dates in history.
    ///   - calendar: Calendar for week calculations.
    /// - Returns: The longest streak in weeks.
    static func longestStreak(
        workoutDates: [Date],
        calendar: Calendar = .autoupdatingCurrent
    ) -> Int {
        guard !workoutDates.isEmpty else { return 0 }

        let sortedWeeks = uniqueWeeks(from: workoutDates, calendar: calendar).sorted()
        guard !sortedWeeks.isEmpty else { return 0 }

        var longest = 1
        var current = 1

        for i in 1..<sortedWeeks.count {
            let expected = weekAfter(sortedWeeks[i - 1], calendar: calendar)
            if sortedWeeks[i] == expected {
                current += 1
                longest = max(longest, current)
            } else if sortedWeeks[i] != sortedWeeks[i - 1] {
                current = 1
            }
        }

        return longest
    }

    // MARK: - Week Identification

    /// A year-week pair for grouping dates by calendar week.
    private struct WeekID: Hashable, Comparable {
        let year: Int
        let week: Int

        static func < (lhs: WeekID, rhs: WeekID) -> Bool {
            if lhs.year != rhs.year { return lhs.year < rhs.year }
            return lhs.week < rhs.week
        }
    }

    private static func weekIdentifier(for date: Date, calendar: Calendar) -> WeekID {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return WeekID(
            year: components.yearForWeekOfYear ?? 0,
            week: components.weekOfYear ?? 0
        )
    }

    private static func uniqueWeeks(from dates: [Date], calendar: Calendar) -> Set<WeekID> {
        Set(dates.map { weekIdentifier(for: $0, calendar: calendar) })
    }

    private static func weekBefore(_ week: WeekID, calendar: Calendar) -> WeekID {
        // Create a date in the given week, subtract 7 days, get new week
        var components = DateComponents()
        components.yearForWeekOfYear = week.year
        components.weekOfYear = week.week
        components.weekday = calendar.firstWeekday
        guard let date = calendar.date(from: components),
              let previousDate = calendar.date(byAdding: .day, value: -7, to: date) else {
            // Fallback: simple math (usually correct)
            if week.week > 1 {
                return WeekID(year: week.year, week: week.week - 1)
            } else {
                return WeekID(year: week.year - 1, week: 52)
            }
        }
        return weekIdentifier(for: previousDate, calendar: calendar)
    }

    private static func weekAfter(_ week: WeekID, calendar: Calendar) -> WeekID {
        var components = DateComponents()
        components.yearForWeekOfYear = week.year
        components.weekOfYear = week.week
        components.weekday = calendar.firstWeekday
        guard let date = calendar.date(from: components),
              let nextDate = calendar.date(byAdding: .day, value: 7, to: date) else {
            if week.week < 52 {
                return WeekID(year: week.year, week: week.week + 1)
            } else {
                return WeekID(year: week.year + 1, week: 1)
            }
        }
        return weekIdentifier(for: nextDate, calendar: calendar)
    }
}
