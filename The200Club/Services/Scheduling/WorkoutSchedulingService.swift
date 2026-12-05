// WorkoutSchedulingService.swift
// The200Club
//
// Coordinates training cycle progression, week template materialization,
// recovery/deload/suspension expiry checks, and scheduled test dates.
//
// Delegates all pure scheduling rules to WeekScheduler, TestScheduler,
// and LevelCalculator in Core/Domain.

import Foundation

/// Resolved training plan summary for a given day.
struct TodayScheduleSummary: Sendable {
    let isTrainingDay: Bool
    let isTestDue: Bool
    let session: SessionDefinition?
    let nextScheduledTestDate: Date?
    let completedWorkoutToday: Bool
}

/// Service managing workout scheduling, cycle progression, and recovery timers.
@MainActor
final class WorkoutSchedulingService {

    private let program: ProgramDefinition
    private let profileRepository: UserProfileRepository
    private let workoutRepository: WorkoutRepository
    private let testResultRepository: TestResultRepository

    init(
        program: ProgramDefinition,
        profileRepository: UserProfileRepository,
        workoutRepository: WorkoutRepository,
        testResultRepository: TestResultRepository
    ) {
        self.program = program
        self.profileRepository = profileRepository
        self.workoutRepository = workoutRepository
        self.testResultRepository = testResultRepository
    }

    // MARK: - Cycle & Recovery Maintenance

    /// Refreshes cycle week index and clears expired deload or suspension periods.
    func refreshCycleAndRecoveryState(for profile: UserProfile, now: Date = Date(), calendar: Calendar = .autoupdatingCurrent) {
        // Clear expired deload
        if profile.isInDeload, let endDate = profile.deloadEndDate, now >= endDate {
            profileRepository.clearDeload(for: profile)
        }

        // Clear expired push-up suspension
        if profile.pushupsSuspended, let endDate = profile.suspensionEndDate, now >= endDate {
            profileRepository.clearSuspension(for: profile)
        }

        // Update cycle week index from cycleStartDate
        guard let cycleStart = profile.cycleStartDate,
              let level = LevelCalculator.programLevel(forLevel: profile.currentLevel, in: program)
        else { return }

        let lengthDays = max(7, level.cycle.lengthDays)
        let position = WeekScheduler.cyclePosition(
            cycleStartDate: cycleStart,
            today: now,
            cycleLengthDays: lengthDays,
            calendar: calendar
        )
        if position.weekIndex != profile.cycleWeekIndex {
            profile.cycleWeekIndex = position.weekIndex
            profile.updatedAt = now
        }
    }

    // MARK: - Week & Today Resolution

    /// Materializes the current week's training schedule for the user's level.
    func currentWeekSchedule(
        for profile: UserProfile,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> [ScheduledDay] {
        guard let level = LevelCalculator.programLevel(forLevel: profile.currentLevel, in: program) else {
            return []
        }

        let templateType = WeekScheduler.templateType(
            forWeekIndex: profile.cycleWeekIndex,
            pattern: level.cycle.pattern
        )
        let template = WeekScheduler.selectTemplate(type: templateType, from: level.weekTemplates)

        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
        components.weekday = 2 // Monday
        let weekStart = calendar.date(from: components) ?? calendar.startOfDay(for: now)

        return WeekScheduler.materializeWeek(
            template: template,
            weekStartDate: weekStart,
            calendar: calendar
        )
    }

    /// Resolves today's session, rest status, and test due status.
    func todaySummary(
        for profile: UserProfile,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> TodayScheduleSummary {
        refreshCycleAndRecoveryState(for: profile, now: now, calendar: calendar)

        let weekday = calendar.component(.weekday, from: now)
        let isoToday = weekday == 1 ? 7 : weekday - 1
        let isTrainingDay = profile.preferredTrainingDays.contains(isoToday)

        let workouts = workoutRepository.fetchAll()
        let completedToday = workouts.contains { calendar.isDate($0.completedAt, inSameDayAs: now) }

        let nextTest = nextScheduledTestDate(for: profile, calendar: calendar)
        let isTestDue = nextTest.map { now >= $0 } ?? false

        guard isTrainingDay,
              let level = LevelCalculator.programLevel(forLevel: profile.currentLevel, in: program)
        else {
            return TodayScheduleSummary(
                isTrainingDay: isTrainingDay,
                isTestDue: isTestDue,
                session: nil,
                nextScheduledTestDate: nextTest,
                completedWorkoutToday: completedToday
            )
        }

        let templateType = WeekScheduler.templateType(
            forWeekIndex: profile.cycleWeekIndex,
            pattern: level.cycle.pattern
        )
        let template = WeekScheduler.selectTemplate(type: templateType, from: level.weekTemplates)
        let dayEntry = template.days.first { $0.day == isoToday }

        let session = dayEntry.flatMap { level.session(withId: $0.sessionId) }
            ?? level.sessions.first(where: { $0.type != .test })
            ?? level.sessions.first

        return TodayScheduleSummary(
            isTrainingDay: true,
            isTestDue: isTestDue,
            session: session,
            nextScheduledTestDate: nextTest,
            completedWorkoutToday: completedToday
        )
    }

    /// Calculates the next scheduled test date based on the latest valid test.
    func nextScheduledTestDate(
        for profile: UserProfile,
        calendar: Calendar = .autoupdatingCurrent
    ) -> Date? {
        let anchorDate = testResultRepository.fetchMostRecentValid()?.testedAt ?? profile.cycleStartDate
        return TestScheduler.nextScheduledTestDate(
            lastTestDate: anchorDate,
            level: profile.currentLevel,
            calendar: calendar
        )
    }

    /// Resolves the best non-test training session for today's workout.
    func resolveWorkoutSession(
        for profile: UserProfile,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> SessionDefinition {
        let level = LevelCalculator.programLevel(forLevel: profile.currentLevel, in: program)
            ?? program.levels[0]

        let templateType = WeekScheduler.templateType(
            forWeekIndex: profile.cycleWeekIndex,
            pattern: level.cycle.pattern
        )
        let template = WeekScheduler.selectTemplate(type: templateType, from: level.weekTemplates)

        let weekday = calendar.component(.weekday, from: now)
        let isoToday = weekday == 1 ? 7 : weekday - 1

        if let todayEntry = template.days.first(where: { $0.day == isoToday }),
           !todayEntry.sessionId.hasSuffix("_TEST"),
           let session = level.session(withId: todayEntry.sessionId) {
            return session
        }

        for entry in template.days where !entry.sessionId.hasSuffix("_TEST") {
            if let session = level.session(withId: entry.sessionId) {
                return session
            }
        }

        return level.sessions.first(where: { $0.type != .test }) ?? level.sessions[0]
    }
}
