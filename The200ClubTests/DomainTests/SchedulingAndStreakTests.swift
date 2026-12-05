// SchedulingAndStreakTests.swift
// The200ClubTests

import XCTest
@testable import The200Club

final class SchedulingAndStreakTests: XCTestCase {

    // MARK: - StreakCalculator

    func testStreakCountsConsecutiveWeeksAndBreaksOnMissedWeek() {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let today = calendar.date(from: DateComponents(year: 2026, month: 6, day: 17))! // Wed
        let oneWeekAgo = calendar.date(byAdding: .day, value: -7, to: today)!
        let twoWeeksAgo = calendar.date(byAdding: .day, value: -14, to: today)!
        let fourWeeksAgo = calendar.date(byAdding: .day, value: -28, to: today)!

        // Workouts in week 0, -1, -2, gap at -3, workout at -4 → current = 3, longest = 3
        let dates = [today, oneWeekAgo, twoWeeksAgo, fourWeeksAgo]
        let current = StreakCalculator.currentStreak(workoutDates: dates, today: today, calendar: calendar)
        XCTAssertEqual(current.weeks, 3)
        XCTAssertTrue(current.isActive)

        let longest = StreakCalculator.longestStreak(workoutDates: dates, calendar: calendar)
        XCTAssertEqual(longest, 3)

        // Multiple sessions in same week only count once
        let sameWeek = [today, calendar.date(byAdding: .day, value: -1, to: today)!]
        XCTAssertEqual(
            StreakCalculator.currentStreak(workoutDates: sameWeek, today: today, calendar: calendar).weeks,
            1
        )
    }

    // MARK: - TestScheduler

    func testIntervalsByLevel() {
        XCTAssertEqual(TestScheduler.testIntervalDays(forLevel: 1), 7)
        XCTAssertEqual(TestScheduler.testIntervalDays(forLevel: 6), 7)
        XCTAssertEqual(TestScheduler.testIntervalDays(forLevel: 7), 14)
        XCTAssertEqual(TestScheduler.testIntervalDays(forLevel: 24), 14)
        XCTAssertEqual(TestScheduler.testIntervalDays(forLevel: 25), 21)
        XCTAssertEqual(TestScheduler.testIntervalDays(forLevel: 40), 21)

        XCTAssertEqual(TestScheduler.confirmationIntervalDays(forLevel: 6), 5)
        XCTAssertEqual(TestScheduler.confirmationIntervalDays(forLevel: 10), 10)
        XCTAssertEqual(TestScheduler.confirmationIntervalDays(forLevel: 20), 14)
    }

    func testManualTestEligibilityWarnings() {
        let now = Date()
        XCTAssertEqual(
            TestScheduler.manualTestEligibility(
                lastTestDate: nil, today: now, level: 5,
                painScore: 5, fatigueScore: 3, hoursRested: 48, preTestRestHours: 24
            ),
            .notRecommended(reason: .pain)
        )
        XCTAssertEqual(
            TestScheduler.manualTestEligibility(
                lastTestDate: nil, today: now, level: 5,
                painScore: 0, fatigueScore: 8, hoursRested: 48, preTestRestHours: 24
            ),
            .notRecommended(reason: .fatigue)
        )
        XCTAssertEqual(
            TestScheduler.manualTestEligibility(
                lastTestDate: nil, today: now, level: 5,
                painScore: 0, fatigueScore: 3, hoursRested: 12, preTestRestHours: 24
            ),
            .notRecommended(reason: .insufficientRest)
        )
        XCTAssertEqual(
            TestScheduler.manualTestEligibility(
                lastTestDate: nil, today: now, level: 5,
                painScore: 1, fatigueScore: 3, hoursRested: 48, preTestRestHours: 24
            ),
            .eligible
        )
    }

    func testFinal200EligibilityChecksAllFiveCriteria() {
        XCTAssertEqual(
            TestScheduler.final200TestEligibility(
                level: 40, confirmedMax: 196, painScore: 1, daysSinceIllness: 20, recoveryScore: 8
            ),
            .eligible
        )

        if case .notEligible(let reasons) = TestScheduler.final200TestEligibility(
            level: 39, confirmedMax: 190, painScore: 3, daysSinceIllness: 5, recoveryScore: 5
        ) {
            XCTAssertEqual(reasons.count, 5)
        } else {
            XCTFail("Expected .notEligible with 5 unmet criteria")
        }
    }

    // MARK: - WeekScheduler

    func testWeekPatternWrappingAndPosition() {
        let pattern = ["build_week", "build_week_b", "test_week"]
        XCTAssertEqual(WeekScheduler.templateType(forWeekIndex: 0, pattern: pattern), .buildWeek)
        XCTAssertEqual(WeekScheduler.templateType(forWeekIndex: 1, pattern: pattern), .buildWeekB)
        XCTAssertEqual(WeekScheduler.templateType(forWeekIndex: 2, pattern: pattern), .testWeek)
        XCTAssertEqual(WeekScheduler.templateType(forWeekIndex: 3, pattern: pattern), .buildWeek)
    }

    // MARK: - ReadinessEvaluator

    func testReadinessSafetyAndVolumeModifiers() {
        let redFlag = ReadinessEvaluator.evaluate(ReadinessInput(
            painScore: 0, painNextDayScore: 0, fatigueScore: 2, recoveryScore: 9,
            sleepHoursLast7DayAvg: 8, daysSinceLastSession: 2, illnessFlag: false, redFlags: ["fainting"]
        ))
        XCTAssertEqual(redFlag.level, .doNotTrain)
        XCTAssertTrue(redFlag.shouldSkipSession)

        let mildPain = ReadinessEvaluator.evaluate(ReadinessInput(
            painScore: 3, painNextDayScore: 0, fatigueScore: 3, recoveryScore: 8,
            sleepHoursLast7DayAvg: 7.5, daysSinceLastSession: 2, illnessFlag: false, redFlags: []
        ))
        XCTAssertEqual(mildPain.level, .low)
        XCTAssertEqual(mildPain.volumeMultiplier, 0.6)
        XCTAssertFalse(mildPain.shouldSkipSession)

        let ready = ReadinessEvaluator.evaluate(ReadinessInput(
            painScore: 0, painNextDayScore: 0, fatigueScore: 2, recoveryScore: 8,
            sleepHoursLast7DayAvg: 7.5, daysSinceLastSession: 2, illnessFlag: false, redFlags: []
        ))
        XCTAssertEqual(ready.level, .high)
        XCTAssertEqual(ready.volumeMultiplier, 1.0)
    }
}
