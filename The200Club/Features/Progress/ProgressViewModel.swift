// ProgressViewModel.swift
// The200Club
//
// View model for the Progress & Statistics screen.
// Computes summary metrics, chart data points, milestones (5..200),
// test history, and level transitions via StatisticsCalculator.

import SwiftUI

struct WeeklyVolumePoint: Identifiable {
    let id = UUID()
    let weekLabel: String
    let totalReps: Int
}

@MainActor
@Observable
final class ProgressViewModel {

    // MARK: - Computed Display Data

    private(set) var stats: TrainingStatistics?
    private(set) var maxChartData: [ProgressDataPoint] = []
    private(set) var weeklyVolumeData: [WeeklyVolumePoint] = []
    private(set) var allMilestones: [Int] = []
    private(set) var achievedMilestones: Set<Int> = []
    private(set) var testHistory: [TestResultLog] = []
    private(set) var levelHistory: [LevelChangeLog] = []
    private(set) var currentLevel: Int = 1
    private(set) var currentMax: Int = 0
    private(set) var bestMax: Int = 0

    private let coordinator: AppCoordinator

    // MARK: - Init

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        reload()
    }

    // MARK: - Data Loading

    func reload() {
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        let workouts = coordinator.workoutRepository.fetchAll()
        let tests = coordinator.testResultRepository.fetchAll()
        let levelChanges = coordinator.levelChangeRepository.fetchAll()

        let workoutRecords = workouts.map { $0.toWorkoutRecord() }
        let testRecords = tests.map { $0.toTestRecord() }

        let computed = StatisticsCalculator.computeStatistics(
            workouts: workoutRecords,
            tests: testRecords,
            today: Date()
        )
        self.stats = computed
        self.currentLevel = profile.currentLevel
        self.currentMax = profile.currentMax
        self.bestMax = max(profile.bestMax, computed.bestMax)

        self.maxChartData = StatisticsCalculator.maxProgressionData(fromTests: testRecords)
        self.weeklyVolumeData = Self.buildWeeklyVolume(from: workouts)
        self.allMilestones = coordinator.program.milestones
        let highestMilestone = (self.bestMax / 5) * 5
        self.achievedMilestones = Set(allMilestones.filter { $0 <= highestMilestone })
        self.testHistory = tests
        self.levelHistory = levelChanges
    }

    // MARK: - Weekly Volume Builder

    private static func buildWeeklyVolume(from workouts: [WorkoutLog]) -> [WeeklyVolumePoint] {
        guard !workouts.isEmpty else { return [] }
        let calendar = Calendar.current
        let today = Date()

        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"

        var points: [WeeklyVolumePoint] = []
        // Last 6 weeks in chronological order
        for weeksAgo in stride(from: 5, through: 0, by: -1) {
            guard let targetDate = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: today),
                  let weekInterval = calendar.dateInterval(of: .weekOfYear, for: targetDate)
            else { continue }

            let reps = workouts
                .filter { $0.completedAt >= weekInterval.start && $0.completedAt < weekInterval.end }
                .reduce(0) { $0 + $1.totalPushupReps }

            points.append(WeeklyVolumePoint(
                weekLabel: formatter.string(from: weekInterval.start),
                totalReps: reps
            ))
        }

        return points
    }
}
