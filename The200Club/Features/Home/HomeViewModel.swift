// HomeViewModel.swift
// The200Club
//
// View model for the Home screen.
// Fetches profile, workout history, and calculates display values.
// No business logic lives here — it delegates to domain calculators.

import SwiftUI

/// View model providing formatted data for the HomeView.
@MainActor
@Observable
final class HomeViewModel {

    // MARK: - Display Properties

    private(set) var displayName: String = ""
    private(set) var currentLevel: Int = 1
    private(set) var currentMax: Int = 0
    private(set) var targetMilestone: Int = 5
    private(set) var phaseName: String? = nil
    private(set) var streakWeeks: Int = 0
    private(set) var streakText: String = "0 wk"
    private(set) var totalWorkouts: Int = 0
    private(set) var levelProgress: Double = 0
    private(set) var isRestDay: Bool = false
    private(set) var todaySessionName: String? = nil
    private(set) var todaySessionSummary: String? = nil
    private(set) var weekDays: [WeekDay] = []
    private(set) var isTestDue: Bool = false
    private(set) var isFinal200Eligible: Bool = false
    private(set) var statusWarning: String? = nil
    private(set) var motivationalLine: String = ""

    private let coordinator: AppCoordinator

    // MARK: - Init

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        reload()
    }

    // MARK: - Greeting

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let base: String
        switch hour {
        case 5..<12:  base = Strings.Home.goodMorning
        case 12..<17: base = Strings.Home.goodAfternoon
        case 17..<22: base = Strings.Home.goodEvening
        default:      base = Strings.Home.welcomeBack
        }
        return displayName.isEmpty ? base : "\(base), \(displayName)"
    }

    // MARK: - Data Loading

    func reload() {
        loadData(from: coordinator)
    }

    private func loadData(from coordinator: AppCoordinator) {
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )

        // Basic stats
        displayName = profile.displayName
        currentMax = profile.currentMax
        currentLevel = profile.currentLevel
        targetMilestone = LevelCalculator.targetMilestone(forLevel: currentLevel)

        // Phase name
        if let phase = coordinator.program.phases.first(where: {
            currentLevel >= $0.levelsFrom && currentLevel <= $0.levelsTo
        }) {
            phaseName = Strings.Phase.name(forRawId: phase.id.rawValue)
        }

        // Level progress (0.0 to 1.0 within current level)
        let levelFloor = (currentLevel - 1) * 5
        let levelRange = 5
        levelProgress = min(1.0, max(0.0, Double(currentMax - levelFloor) / Double(levelRange)))

        // Workout count and streak
        let allWorkouts = coordinator.workoutRepository.fetchAll()
        totalWorkouts = allWorkouts.count

        let workoutDates = allWorkouts.map(\.completedAt)
        let streak = StreakCalculator.currentStreak(
            workoutDates: workoutDates,
            today: Date()
        )
        streakWeeks = streak.weeks
        streakText = Strings.Common.weeksCount(streak.weeks)

        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        motivationalLine = Strings.Home.dailyMotivation(
            targetMilestone: targetMilestone,
            streakWeeks: streak.weeks,
            dayOfYear: dayOfYear
        )

        // Today's schedule & cycle maintenance via WorkoutSchedulingService
        let todaySummary = coordinator.workoutScheduler.todaySummary(for: profile)
        isRestDay = !todaySummary.isTrainingDay
        isTestDue = todaySummary.isTestDue

        if todaySummary.isTrainingDay {
            let programLevel = LevelCalculator.programLevel(
                forLevel: currentLevel,
                in: coordinator.program
            )
            todaySessionName = todaySummary.session?.name ?? Strings.Workout.mainWork
            if let minutes = todaySummary.session?.estimatedMinutes {
                todaySessionSummary = Strings.Home.sessionSummary(level: currentLevel, minutes: minutes)
            } else if let count = programLevel?.sessions.count {
                todaySessionSummary = Strings.Home.sessionCountSummary(level: currentLevel, count: count)
            } else {
                todaySessionSummary = "\(Strings.Home.level) \(currentLevel)"
            }
        } else {
            todaySessionName = nil
            todaySessionSummary = nil
        }

        let latestTwo = coordinator.testResultRepository.latestTwoValidScores()
        let confirmed = LevelCalculator.confirmedMax(fromLatestTests: latestTwo)
        let lastCheckIn = coordinator.checkInRepository.fetchMostRecent()
        let finalCheck = TestScheduler.final200TestEligibility(
            level: currentLevel,
            confirmedMax: confirmed,
            painScore: lastCheckIn?.painScore ?? 0,
            daysSinceIllness: nil,
            recoveryScore: lastCheckIn?.recoveryScore ?? 7
        )
        isFinal200Eligible = (finalCheck == .eligible)

        if profile.pushupsSuspended {
            statusWarning = Strings.Home.trainingPaused
        } else if profile.isInDeload {
            statusWarning = Strings.Home.deloadActive
        } else {
            statusWarning = nil
        }

        // Week days
        weekDays = buildWeekDays(
            trainingDays: Set(profile.preferredTrainingDays),
            workouts: allWorkouts
        )
    }

    // MARK: - Week Day Builder

    private func buildWeekDays(
        trainingDays: Set<Int>,
        workouts: [WorkoutLog]
    ) -> [WeekDay] {
        let calendar = Calendar.current
        let today = Date()

        // Find Monday of current week
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)
        components.weekday = 2 // Monday
        guard let monday = calendar.date(from: components) else { return [] }

        let formatter = DateFormatter()
        formatter.locale = AppLocalization.shared.effectiveLocale

        // shortWeekdaySymbols: [Sun, Mon, Tue, Wed, Thu, Fri, Sat]
        let symbols = formatter.shortWeekdaySymbols ?? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]

        return (0..<7).map { offset in
            let date = calendar.date(byAdding: .day, value: offset, to: monday) ?? today
            let isoDay = offset + 1 // 1=Mon through 7=Sun
            let isToday = calendar.isDate(date, inSameDayAs: today)
            let isTraining = trainingDays.contains(isoDay)

            // Check if there's a completed workout for this day
            let isCompleted = workouts.contains { log in
                calendar.isDate(log.completedAt, inSameDayAs: date)
            }

            // Map ISO day to Calendar weekday symbol index
            let symbolIndex = isoDay == 7 ? 0 : isoDay  // Sun=0, Mon=1, ...

            return WeekDay(
                id: isoDay,
                shortName: String(symbols[symbolIndex].prefix(2)),
                isToday: isToday,
                isTrainingDay: isTraining,
                isCompleted: isCompleted,
                isPast: date < calendar.startOfDay(for: today)
            )
        }
    }

}

// MARK: - Week Day Model

struct WeekDay: Identifiable {
    let id: Int
    let shortName: String
    let isToday: Bool
    let isTrainingDay: Bool
    let isCompleted: Bool
    let isPast: Bool

    func backgroundColor(theme: any AppColorTheme) -> Color {
        if isCompleted {
            return theme.success
        } else if isPast && isTrainingDay {
            return theme.warning.opacity(0.6)
        } else if isTrainingDay {
            return theme.surfaceSecondary
        } else {
            return .clear
        }
    }
}
