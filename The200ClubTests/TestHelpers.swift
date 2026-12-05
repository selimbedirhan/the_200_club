// TestHelpers.swift
// The200ClubTests
//
// Shared factories for unit tests.

import Foundation
@testable import The200Club

enum TestHelpers {

    /// Builds a healthy baseline AdaptiveInput where no safety, gap, fatigue,
    /// or regression rules trigger, making it easy to isolate individual rules.
    static func makeAdaptiveInput(
        currentLevel: Int = 5,
        currentMax: Int = 22,
        previousMax: Int = 20,
        bestMax: Int = 22,
        targetMilestone: Int = 25,
        newTestAvailable: Bool = false,
        latestTwoValidTests: [Int] = [20, 22],
        daysBetweenLatestTwoTests: Int? = 7,
        sessionRPEAverage: Double = 6.5,
        rirAverageKeySets: Double = 2.5,
        painMax: Int = 0,
        painNextDayMax: Int = 0,
        painDaysGE4: Int = 0,
        painSessionsConsecutive3To4: Int = 0,
        fatigueScore: Int = 3,
        fatigueScorePrev: Int = 3,
        recoveryScore: Int = 8,
        recoveryScoreLowDaysConsecutive: Int = 0,
        sleepHoursAvg7d: Double = 7.5,
        completedSessions: Int = 6,
        plannedSessions: Int = 6,
        daysSinceLastSession: Int = 2,
        testsSinceBest: Int = 0,
        consecutiveSubstantialDrops: Int = 0,
        illnessFlag: Bool = false,
        redFlags: [String] = [],
        maxLevelJump: Int = 2,
        confirmationTestsRequired: Int = 2,
        minCompletionRatio14D: Double = 0.80,
        maxPainScore: Int = 2,
        maxFatigueScore: Int = 6,
        minRecoveryScore: Int = 6,
        maxAvgSessionRPE: Double = 8.5
    ) -> AdaptiveInput {
        AdaptiveInput(
            currentLevel: currentLevel,
            currentMax: currentMax,
            previousMax: previousMax,
            bestMax: bestMax,
            targetMilestone: targetMilestone,
            newTestAvailable: newTestAvailable,
            latestTwoValidTests: latestTwoValidTests,
            daysBetweenLatestTwoTests: daysBetweenLatestTwoTests,
            sessionRPEAverage: sessionRPEAverage,
            rirAverageKeySets: rirAverageKeySets,
            painMax: painMax,
            painNextDayMax: painNextDayMax,
            painDaysGE4: painDaysGE4,
            painSessionsConsecutive3To4: painSessionsConsecutive3To4,
            fatigueScore: fatigueScore,
            fatigueScorePrev: fatigueScorePrev,
            recoveryScore: recoveryScore,
            recoveryScoreLowDaysConsecutive: recoveryScoreLowDaysConsecutive,
            sleepHoursAvg7d: sleepHoursAvg7d,
            completedSessions: completedSessions,
            plannedSessions: plannedSessions,
            daysSinceLastSession: daysSinceLastSession,
            testsSinceBest: testsSinceBest,
            consecutiveSubstantialDrops: consecutiveSubstantialDrops,
            illnessFlag: illnessFlag,
            redFlags: redFlags,
            maxLevelJump: maxLevelJump,
            confirmationTestsRequired: confirmationTestsRequired,
            minCompletionRatio14D: minCompletionRatio14D,
            maxPainScore: maxPainScore,
            maxFatigueScore: maxFatigueScore,
            minRecoveryScore: minRecoveryScore,
            maxAvgSessionRPE: maxAvgSessionRPE
        )
    }

    /// Loads the bundled pushup200_program.json for tests.
    static func loadProgram() throws -> ProgramDefinition {
        if let bundled = try? ProgramLoader.loadProgram(named: "pushup200_program", in: Bundle(for: BundleAnchor.self)) {
            return bundled
        }
        return try ProgramLoader.loadBundledProgram()
    }
}

private final class BundleAnchor {}
