// CalendarViewModel.swift
// The200Club
//
// View model for the monthly training calendar.
// Maps workout logs, test logs, and the user's preferred training
// days onto a monthly grid with per-day drill-down details.

import SwiftUI

enum CalendarDayStatus: Equatable {
    case empty
    case rest
    case scheduled
    case workoutCompleted
    case testCompleted
    case missed
}

struct CalendarDayItem: Identifiable {
    let id: Date
    let date: Date
    let dayNumber: Int
    let isInCurrentMonth: Bool
    let isToday: Bool
    let status: CalendarDayStatus
    let workouts: [WorkoutLog]
    let tests: [TestResultLog]
}

@MainActor
@Observable
final class CalendarViewModel {

    // MARK: - State

    private(set) var displayedMonth: Date
    private(set) var selectedDate: Date
    private(set) var days: [CalendarDayItem] = []

    private var trainingDays: Set<Int> = [1, 3, 5]
    private var profileCreatedAt: Date = Date()
    private var allWorkouts: [WorkoutLog] = []
    private var allTests: [TestResultLog] = []

    private let coordinator: AppCoordinator
    private let calendar = Calendar.current

    // MARK: - Init

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        let now = Date()
        self.displayedMonth = Calendar.current.date(
            from: Calendar.current.dateComponents([.year, .month], from: now)
        ) ?? now
        self.selectedDate = Calendar.current.startOfDay(for: now)
        reload()
    }

    // MARK: - Actions

    func reload() {
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        trainingDays = Set(profile.preferredTrainingDays)
        profileCreatedAt = calendar.startOfDay(for: profile.createdAt)
        allWorkouts = coordinator.workoutRepository.fetchAll()
        allTests = coordinator.testResultRepository.fetchAll()
        rebuildMonthGrid()
    }

    func previousMonth() {
        if let prev = calendar.date(byAdding: .month, value: -1, to: displayedMonth) {
            displayedMonth = prev
            rebuildMonthGrid()
        }
    }

    func nextMonth() {
        if let next = calendar.date(byAdding: .month, value: 1, to: displayedMonth) {
            displayedMonth = next
            rebuildMonthGrid()
        }
    }

    func jumpToToday() {
        let now = Date()
        displayedMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: now)
        ) ?? now
        selectedDate = calendar.startOfDay(for: now)
        rebuildMonthGrid()
    }

    func selectDate(_ date: Date) {
        selectedDate = calendar.startOfDay(for: date)
    }

    // MARK: - Display Properties

    var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = AppLocalization.shared.effectiveLocale
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: displayedMonth).capitalized
    }

    var weekdayHeaders: [String] {
        let formatter = DateFormatter()
        formatter.locale = AppLocalization.shared.effectiveLocale
        let symbols = formatter.veryShortWeekdaySymbols ?? ["S","M","T","W","T","F","S"]
        // Monday-first ordering (Mon..Sun)
        return [symbols[1], symbols[2], symbols[3], symbols[4], symbols[5], symbols[6], symbols[0]]
    }

    var selectedDayItem: CalendarDayItem? {
        days.first { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    var selectedDateFormatted: String {
        let formatter = DateFormatter()
        formatter.locale = AppLocalization.shared.effectiveLocale
        formatter.dateStyle = .long
        return formatter.string(from: selectedDate)
    }

    // MARK: - Grid Builder

    private func rebuildMonthGrid() {
        guard let monthStart = calendar.date(
            from: calendar.dateComponents([.year, .month], from: displayedMonth)
        ),
              let daysRange = calendar.range(of: .day, in: .month, for: monthStart)
        else {
            days = []
            return
        }

        // Convert Calendar weekday (1=Sun..7=Sat) to ISO (1=Mon..7=Sun)
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let isoFirst = firstWeekday == 1 ? 7 : firstWeekday - 1
        let leadingEmptyDays = isoFirst - 1

        let todayStart = calendar.startOfDay(for: Date())
        var items: [CalendarDayItem] = []

        // Leading days from previous month
        if leadingEmptyDays > 0 {
            for offset in stride(from: -leadingEmptyDays, to: 0, by: 1) {
                if let date = calendar.date(byAdding: .day, value: offset, to: monthStart) {
                    items.append(buildDayItem(
                        date: date,
                        isInMonth: false,
                        todayStart: todayStart
                    ))
                }
            }
        }

        // Days in current month
        for day in daysRange {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: monthStart) {
                items.append(buildDayItem(
                    date: date,
                    isInMonth: true,
                    todayStart: todayStart
                ))
            }
        }

        // Trailing days to complete the 7-column row
        let remainder = items.count % 7
        if remainder != 0, let lastDate = items.last?.date {
            let trailingCount = 7 - remainder
            for offset in 1...trailingCount {
                if let date = calendar.date(byAdding: .day, value: offset, to: lastDate) {
                    items.append(buildDayItem(
                        date: date,
                        isInMonth: false,
                        todayStart: todayStart
                    ))
                }
            }
        }

        days = items
    }

    private func buildDayItem(
        date: Date,
        isInMonth: Bool,
        todayStart: Date
    ) -> CalendarDayItem {
        let dayStart = calendar.startOfDay(for: date)
        let dayNumber = calendar.component(.day, from: date)
        let isToday = calendar.isDate(dayStart, inSameDayAs: todayStart)

        let dayWorkouts = allWorkouts.filter { calendar.isDate($0.completedAt, inSameDayAs: dayStart) }
        let dayTests = allTests.filter { calendar.isDate($0.testedAt, inSameDayAs: dayStart) }

        let weekday = calendar.component(.weekday, from: dayStart)
        let isoWeekday = weekday == 1 ? 7 : weekday - 1
        let isTrainingDay = trainingDays.contains(isoWeekday)

        let status: CalendarDayStatus
        if !dayTests.isEmpty {
            status = .testCompleted
        } else if !dayWorkouts.isEmpty {
            status = .workoutCompleted
        } else if dayStart < todayStart && dayStart >= profileCreatedAt && isTrainingDay {
            status = .missed
        } else if isTrainingDay && dayStart >= todayStart {
            status = .scheduled
        } else if isInMonth {
            status = .rest
        } else {
            status = .empty
        }

        return CalendarDayItem(
            id: dayStart,
            date: dayStart,
            dayNumber: dayNumber,
            isInCurrentMonth: isInMonth,
            isToday: isToday,
            status: status,
            workouts: dayWorkouts,
            tests: dayTests
        )
    }
}
