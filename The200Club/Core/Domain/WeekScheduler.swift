// WeekScheduler.swift
// The200Club
//
// Pure functions for materializing week templates into concrete
// daily training schedules. Handles build weeks, alternating weeks,
// test weeks, and post-test day shifting.
//
// Source of truth: pushup200_program.json — levels[].week_templates,
// levels[].cycle, progression_rules.post_test_shift_rule
//
// All functions are pure and independently testable.

import Foundation

/// A single day in a materialized training schedule.
struct ScheduledDay: Sendable, Identifiable {
    let id: UUID
    let date: Date
    let dayOfWeek: Int
    let sessionId: String?
    let volumeMultiplier: Double
    let isOptional: Bool
    let isRestDay: Bool
    let isTestDay: Bool
}

/// Pure functions for building weekly training schedules.
enum WeekScheduler {

    /// Determines which week template to use for a given cycle position.
    ///
    /// Uses the cycle pattern (e.g., ["build_week", "test_week"] or
    /// ["build_week", "build_week_b", "test_week"]) to decide.
    ///
    /// - Parameters:
    ///   - weekIndex: Zero-based index within the cycle (0 = first week).
    ///   - pattern: The cycle's pattern array from the level definition.
    /// - Returns: The template type to use.
    static func templateType(
        forWeekIndex weekIndex: Int,
        pattern: [String]
    ) -> WeekTemplateType {
        guard !pattern.isEmpty else { return .buildWeek }
        let index = weekIndex % pattern.count
        return WeekTemplateType(rawValue: pattern[index]) ?? .buildWeek
    }

    /// Selects the appropriate week template from the level's templates.
    ///
    /// - Parameters:
    ///   - type: Which template type to use.
    ///   - templates: The level's available week templates.
    /// - Returns: The selected template, falling back to buildWeek.
    static func selectTemplate(
        type: WeekTemplateType,
        from templates: WeekTemplates
    ) -> WeekTemplate {
        switch type {
        case .buildWeek:
            return templates.buildWeek
        case .buildWeekB:
            return templates.buildWeekB ?? templates.buildWeek
        case .testWeek:
            return templates.testWeek
        }
    }

    /// Materializes a week template into a list of scheduled days.
    ///
    /// - Parameters:
    ///   - template: The week template to materialize.
    ///   - weekStartDate: The Monday (or first day) of the target week.
    ///   - calendar: Calendar for date math.
    /// - Returns: Ordered list of scheduled days for the week.
    static func materializeWeek(
        template: WeekTemplate,
        weekStartDate: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> [ScheduledDay] {
        var days: [ScheduledDay] = []

        // Create entries for session days
        for entry in template.days {
            let dayOffset = entry.day - 1 // day 1 = offset 0
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStartDate) else {
                continue
            }
            days.append(ScheduledDay(
                id: UUID(),
                date: date,
                dayOfWeek: entry.day,
                sessionId: entry.sessionId,
                volumeMultiplier: entry.volumeMultiplier,
                isOptional: entry.optional,
                isRestDay: false,
                isTestDay: entry.sessionId.hasSuffix("_TEST")
            ))
        }

        // Create entries for rest days
        for restDay in template.restDays {
            let dayOffset = restDay - 1
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStartDate) else {
                continue
            }
            // Only add rest day if no session is already on that day
            guard !days.contains(where: { $0.dayOfWeek == restDay }) else { continue }
            days.append(ScheduledDay(
                id: UUID(),
                date: date,
                dayOfWeek: restDay,
                sessionId: nil,
                volumeMultiplier: 1.0,
                isOptional: false,
                isRestDay: true,
                isTestDay: false
            ))
        }

        return days.sorted { $0.dayOfWeek < $1.dayOfWeek }
    }

    // MARK: - Cycle Position

    /// Calculates the current position within a training cycle.
    ///
    /// - Parameters:
    ///   - cycleStartDate: When the current cycle began.
    ///   - today: Current date.
    ///   - cycleLengthDays: Total cycle length in days.
    ///   - calendar: Calendar for date math.
    /// - Returns: Tuple of (weekIndex, dayInWeek) both zero-based.
    static func cyclePosition(
        cycleStartDate: Date,
        today: Date,
        cycleLengthDays: Int,
        calendar: Calendar = .autoupdatingCurrent
    ) -> (weekIndex: Int, dayInWeek: Int) {
        let daysSinceStart = calendar.dateComponents([.day], from: cycleStartDate, to: today).day ?? 0
        let dayInCycle = daysSinceStart % cycleLengthDays
        let weekIndex = dayInCycle / 7
        let dayInWeek = dayInCycle % 7
        return (weekIndex, dayInWeek)
    }

    /// Returns what the user should do today based on the schedule.
    ///
    /// - Parameters:
    ///   - schedule: The materialized week schedule.
    ///   - today: Current date.
    ///   - calendar: Calendar for comparison.
    /// - Returns: The scheduled day for today, or nil if not scheduled.
    static func todayActivity(
        from schedule: [ScheduledDay],
        today: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> ScheduledDay? {
        schedule.first { calendar.isDate($0.date, inSameDayAs: today) }
    }
}
