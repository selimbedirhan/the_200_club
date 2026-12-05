// StatisticsCalculator.swift
// The200Club
//
// Pure functions for computing training statistics from workout
// and test history. Used by the Progress and Statistics features.
//
// All functions are pure: (History) → Statistics.
// No persistence, no side effects.

import Foundation

/// Summary statistics for a user's training history.
struct TrainingStatistics: Sendable {
    /// Total number of workouts completed.
    let totalWorkouts: Int

    /// Total number of tests taken.
    let totalTests: Int

    /// Total push-up reps across all workouts.
    let totalReps: Int

    /// Current max push-up count.
    let currentMax: Int

    /// All-time best max push-up count.
    let bestMax: Int

    /// Current level (1–40).
    let currentLevel: Int

    /// Current streak in weeks.
    let currentStreakWeeks: Int

    /// Longest streak ever in weeks.
    let longestStreakWeeks: Int

    /// Average workouts per week (over all training history).
    let averageWorkoutsPerWeek: Double

    /// Average RPE across all sessions.
    let averageRPE: Double?

    /// Total training days (days with at least one workout).
    let totalTrainingDays: Int

    /// Date of the first workout.
    let firstWorkoutDate: Date?

    /// Date of the most recent workout.
    let lastWorkoutDate: Date?

    /// Milestones achieved so far.
    let milestonesAchieved: [Int]
}

/// A single data point for progress charts.
struct ProgressDataPoint: Sendable, Identifiable {
    let id: UUID
    let date: Date
    let value: Double
    let label: String
}

/// Pure functions for computing training statistics.
enum StatisticsCalculator {

    /// Computes summary statistics from workout and test records.
    ///
    /// - Parameters:
    ///   - workouts: Completed workout records with dates, reps, and RPE.
    ///   - tests: Test results with dates and scores.
    ///   - today: Current date for streak calculation.
    ///   - calendar: Calendar for date math.
    /// - Returns: Computed statistics.
    static func computeStatistics(
        workouts: [WorkoutRecord],
        tests: [TestRecord],
        today: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> TrainingStatistics {
        let totalReps = workouts.reduce(0) { $0 + $1.totalReps }
        let workoutDates = workouts.map(\.date)
        let currentStreak = StreakCalculator.currentStreak(
            workoutDates: workoutDates,
            today: today,
            calendar: calendar
        )
        let longestStreak = StreakCalculator.longestStreak(
            workoutDates: workoutDates,
            calendar: calendar
        )

        let currentMax = tests.map(\.score).max() ?? 0
        let bestMax = currentMax // Same in V1 (no regression tracking yet)
        let currentLevel = LevelCalculator.level(forCurrentMax: currentMax)

        // Average workouts per week
        let averagePerWeek: Double
        if let first = workoutDates.min() {
            let totalWeeks = max(1, calendar.dateComponents([.weekOfYear], from: first, to: today).weekOfYear ?? 1)
            averagePerWeek = Double(workouts.count) / Double(totalWeeks)
        } else {
            averagePerWeek = 0
        }

        // Average RPE
        let rpeValues = workouts.compactMap(\.rpe)
        let averageRPE = rpeValues.isEmpty ? nil : rpeValues.reduce(0, +) / Double(rpeValues.count)

        // Training days
        let uniqueDays = Set(workoutDates.map { calendar.startOfDay(for: $0) })

        // Milestones achieved
        let milestones = milestonesAchieved(fromTests: tests)

        return TrainingStatistics(
            totalWorkouts: workouts.count,
            totalTests: tests.count,
            totalReps: totalReps,
            currentMax: currentMax,
            bestMax: bestMax,
            currentLevel: currentLevel,
            currentStreakWeeks: currentStreak.weeks,
            longestStreakWeeks: longestStreak,
            averageWorkoutsPerWeek: averagePerWeek,
            averageRPE: averageRPE,
            totalTrainingDays: uniqueDays.count,
            firstWorkoutDate: workoutDates.min(),
            lastWorkoutDate: workoutDates.max(),
            milestonesAchieved: milestones
        )
    }

    /// Returns all milestones (multiples of 5) achieved based on test history.
    ///
    /// - Parameter tests: All test results.
    /// - Returns: Sorted list of achieved milestones.
    static func milestonesAchieved(fromTests tests: [TestRecord]) -> [Int] {
        guard let best = tests.map(\.score).max(), best > 0 else { return [] }
        let highestMilestone = (best / 5) * 5
        return stride(from: 5, through: highestMilestone, by: 5).map { $0 }
    }

    /// Generates data points for a max progression chart.
    ///
    /// - Parameter tests: All test results, in any order.
    /// - Returns: Chronologically sorted data points.
    static func maxProgressionData(fromTests tests: [TestRecord]) -> [ProgressDataPoint] {
        tests
            .sorted { $0.date < $1.date }
            .map { test in
                ProgressDataPoint(
                    id: UUID(),
                    date: test.date,
                    value: Double(test.score),
                    label: "\(test.score) reps"
                )
            }
    }
}

// MARK: - Input Records

/// A lightweight record of a completed workout (for statistics input).
///
/// This is NOT a persistence model — it's a pure data transfer type
/// used to decouple statistics calculation from the data layer.
struct WorkoutRecord: Sendable {
    let date: Date
    let totalReps: Int
    let rpe: Double?
}

/// A lightweight record of a test result (for statistics input).
struct TestRecord: Sendable {
    let date: Date
    let score: Int
}
