// TestViewModel.swift
// The200Club
//
// Manages the max test flow (manual "Test My Max", scheduled test,
// and Final 200 Test).
//
// Responsibilities:
//   - Evaluates test eligibility (never blocks manual testing; displays
//     warnings when pain, fatigue, or rest aren't ideal)
//   - Computes ramp-up sets from StandardMaxTest
//   - Records append-only TestResultLog
//   - Evaluates AdaptiveEngine for advancement/regression and records
//     LevelChangeLog transitions
//   - Detects new 5-rep milestones for celebration UI

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum TestStage: Equatable {
    case instructions
    case rampUp
    case attempt
    case result
}

struct RampSetItem: Identifiable, Equatable {
    let id = UUID()
    let setNumber: Int
    let targetReps: Int
    let restSeconds: Int
}

@MainActor
@Observable
final class TestViewModel: Identifiable {

    let id = UUID()

    // MARK: - Inputs & Mode

    let isManual: Bool
    let isFinal200Attempt: Bool

    // MARK: - State

    private(set) var stage: TestStage = .instructions
    private(set) var eligibilityWarning: String? = nil
    private(set) var rampSets: [RampSetItem] = []
    private(set) var completedRampSetIds: Set<UUID> = []

    var repsInputText: String = ""
    var testRPE: Double = 9.0
    var painAfter: Double = 0
    var notes: String = ""

    // MARK: - Results

    private(set) var previousMax: Int = 0
    private(set) var recordedScore: Int = 0
    private(set) var previousLevel: Int = 1
    private(set) var newLevel: Int = 1
    private(set) var reachedMilestone: Int? = nil
    private(set) var adaptiveOutput: AdaptiveOutput? = nil
    private(set) var needsConfirmationTest: Bool = false

    let startedAt: Date = Date()
    private let coordinator: AppCoordinator

    // MARK: - Init

    init(coordinator: AppCoordinator, isManual: Bool = true, isFinal200Attempt: Bool = false) {
        self.coordinator = coordinator
        self.isManual = isManual
        self.isFinal200Attempt = isFinal200Attempt

        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        self.previousMax = profile.currentMax
        self.previousLevel = profile.currentLevel
        self.newLevel = profile.currentLevel

        evaluateEligibility(profile: profile)
        buildRampSets(profile: profile)
    }

    // MARK: - Setup

    private func evaluateEligibility(profile: UserProfile) {
        let lastTest = coordinator.testResultRepository.fetchMostRecentValid()?.testedAt
        let lastCheckIn = coordinator.checkInRepository.fetchMostRecent()
        let lastWorkout = coordinator.workoutRepository.fetchMostRecent()?.completedAt

        let hoursRested: Double
        if let lastWorkout {
            hoursRested = Date().timeIntervalSince(lastWorkout) / 3600.0
        } else {
            hoursRested = 72
        }

        let programLevel = LevelCalculator.programLevel(
            forLevel: profile.currentLevel,
            in: coordinator.program
        )
        let preTestRest = programLevel?.cycle.preTestRestHours ?? 24

        let eligibility = TestScheduler.manualTestEligibility(
            lastTestDate: lastTest,
            today: Date(),
            level: profile.currentLevel,
            painScore: lastCheckIn?.painScore ?? 0,
            fatigueScore: lastCheckIn?.fatigueScore ?? 3,
            hoursRested: hoursRested,
            preTestRestHours: preTestRest
        )

        switch eligibility {
        case .eligible:
            eligibilityWarning = nil
        case .notRecommended(let reason):
            switch reason {
            case .pain:
                eligibilityWarning = Strings.Extra.testWarningPain
            case .fatigue:
                eligibilityWarning = Strings.Extra.testWarningFatigue
            case .insufficientRest:
                eligibilityWarning = Strings.Extra.testWarningRest(hours: preTestRest)
            }
        }
    }

    private func buildRampSets(profile: UserProfile) {
        let standardTest = coordinator.program.testingProtocol.standardMaxTest
        let ramp = standardTest.rampSets

        if profile.currentMax <= 0 {
            rampSets = ramp.unknownPreviousMaxReps.enumerated().map { idx, reps in
                RampSetItem(setNumber: idx + 1, targetReps: reps, restSeconds: ramp.restSeconds)
            }
        } else {
            rampSets = ramp.percentsOfPreviousMax.enumerated().map { idx, percent in
                let raw = Int(floor(percent * Double(profile.currentMax)))
                let clamped = max(ramp.minReps, min(ramp.maxReps, raw))
                return RampSetItem(setNumber: idx + 1, targetReps: clamped, restSeconds: ramp.restSeconds)
            }
        }
    }

    var restBeforeTestSeconds: Int {
        let restConfig = coordinator.program.testingProtocol.standardMaxTest.restBeforeTestSeconds
        return previousLevel <= 16 ? restConfig.levels116 : restConfig.levels1740
    }

    var parsedReps: Int? {
        guard let value = Int(repsInputText), value >= 0, value <= 500 else { return nil }
        return value
    }

    var isNewPersonalBest: Bool {
        recordedScore > previousMax
    }

    // MARK: - Navigation Actions

    func startRampUp() {
        stage = rampSets.isEmpty ? .attempt : .rampUp
    }

    func toggleRampSet(_ id: UUID) {
        if completedRampSetIds.contains(id) {
            completedRampSetIds.remove(id)
        } else {
            completedRampSetIds.insert(id)
        }
    }

    func proceedToAttempt() {
        stage = .attempt
    }

    // MARK: - Submit Result

    func submitResult() {
        guard let score = parsedReps else { return }
        recordedScore = score

        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        let programLevel = LevelCalculator.programLevel(
            forLevel: profile.currentLevel,
            in: coordinator.program
        ) ?? coordinator.program.levels[0]

        let testType: TestType = {
            if isFinal200Attempt { return .final200 }
            if !profile.baselineTestCompleted { return .baseline }
            return .standardMax
        }()

        let targetMilestone = LevelCalculator.targetMilestone(forLevel: profile.currentLevel)
        let previousValidTests = coordinator.testResultRepository.latestTwoValidScores()
        let isConfirming = (previousValidTests.last ?? 0) >= targetMilestone && score >= targetMilestone

        // Save append-only TestResultLog
        let log = TestResultLog(
            testType: testType,
            score: score,
            isValid: true,
            testedAt: Date(),
            levelAtTime: profile.currentLevel,
            previousMax: previousMax,
            wasManual: isManual,
            wasConfirmation: isConfirming,
            durationSeconds: Int(Date().timeIntervalSince(startedAt)),
            testRPE: testRPE,
            painScoreAfter: Int(painAfter),
            notes: notes,
            programVersion: coordinator.program.version
        )
        coordinator.testResultRepository.save(log)

        if !profile.baselineTestCompleted {
            coordinator.profileRepository.completeBaselineTest(for: profile)
        }

        // Check milestone crossed (every 5 reps)
        let prevMilestone = (previousMax / 5) * 5
        let newMilestone = (score / 5) * 5
        if newMilestone > prevMilestone && newMilestone >= 5 {
            reachedMilestone = newMilestone
        }

        // Update currentMax/bestMax on profile (preserve level evaluation via AdaptiveEngine)
        let oldLevel = profile.currentLevel
        if score > profile.bestMax {
            profile.bestMax = score
            profile.testsSinceBest = 0
            profile.consecutiveSubstantialDrops = 0
            profile.stagnationOffsetPercent = 0
        } else {
            profile.testsSinceBest += 1
        }
        profile.currentMax = score
        profile.updatedAt = Date()

        // Evaluate AdaptiveEngine with new test
        let latestTwo = coordinator.testResultRepository.latestTwoValidScores()
        let daysBetween = coordinator.testResultRepository.daysBetweenLatestTwoTests()
        let recentWorkouts14d = coordinator.workoutRepository.fetchLastNDays(14)
        let avgRPE = coordinator.workoutRepository.averageRPE(lastN: 5) ?? 7.0
        let lastCheckIn = coordinator.checkInRepository.fetchMostRecent()
        let lastWorkout = coordinator.workoutRepository.fetchMostRecent()
        let daysSinceSession: Int
        if let lastWorkout {
            daysSinceSession = Calendar.current.dateComponents([.day], from: lastWorkout.completedAt, to: Date()).day ?? 0
        } else {
            daysSinceSession = 0
        }

        let input = AdaptiveInput(
            currentLevel: oldLevel,
            currentMax: score,
            previousMax: previousMax,
            bestMax: profile.bestMax,
            targetMilestone: targetMilestone,
            newTestAvailable: true,
            latestTwoValidTests: latestTwo,
            daysBetweenLatestTwoTests: daysBetween,
            sessionRPEAverage: avgRPE,
            rirAverageKeySets: 2.0,
            painMax: max(Int(painAfter), lastCheckIn?.painScore ?? 0),
            painNextDayMax: lastCheckIn?.painNextDayScore ?? 0,
            painDaysGE4: coordinator.checkInRepository.painDaysGE4Last14Days(),
            painSessionsConsecutive3To4: coordinator.checkInRepository.consecutivePain3To4Sessions(),
            fatigueScore: lastCheckIn?.fatigueScore ?? 3,
            fatigueScorePrev: lastCheckIn?.fatigueScore ?? 3,
            recoveryScore: lastCheckIn?.recoveryScore ?? 7,
            recoveryScoreLowDaysConsecutive: coordinator.checkInRepository.consecutiveLowRecoveryDays(),
            sleepHoursAvg7d: coordinator.checkInRepository.averageSleepLast7Days(),
            completedSessions: recentWorkouts14d.count,
            plannedSessions: max(1, programLevel.weeklyFrequencyPushupDays * 2),
            daysSinceLastSession: daysSinceSession,
            testsSinceBest: profile.testsSinceBest,
            consecutiveSubstantialDrops: profile.consecutiveSubstantialDrops,
            illnessFlag: lastCheckIn?.illnessFlag ?? false,
            redFlags: lastCheckIn?.redFlags ?? [],
            maxLevelJump: programLevel.advancementRule.maxLevelJump,
            confirmationTestsRequired: programLevel.advancementRule.confirmationTestsRequired,
            minCompletionRatio14D: programLevel.advancementRule.minCompletionRatio14D,
            maxPainScore: programLevel.advancementRule.maxPainScore,
            maxFatigueScore: programLevel.advancementRule.maxFatigueScore,
            minRecoveryScore: programLevel.advancementRule.minRecoveryScore,
            maxAvgSessionRPE: programLevel.advancementRule.maxAvgSessionRpe
        )

        let decision = AdaptiveEngine.evaluate(input)
        adaptiveOutput = decision
        coordinator.profileRepository.applyAdaptiveDecision(decision, for: profile)

        // Apply level change (if R17 advanced or R14 regressed)
        if let assignedLevel = decision.newLevel, assignedLevel != oldLevel {
            profile.currentLevel = assignedLevel
            newLevel = assignedLevel
            let reason: LevelChangeReason = assignedLevel > oldLevel ? .advancement : .regression
            let changeLog = LevelChangeLog(
                fromLevel: oldLevel,
                toLevel: assignedLevel,
                reason: reason,
                triggeredByRule: decision.ruleId,
                currentMaxAtTime: score,
                confirmedMax: LevelCalculator.confirmedMax(fromLatestTests: latestTwo),
                programVersion: coordinator.program.version
            )
            coordinator.levelChangeRepository.save(changeLog)
        } else if let delta = decision.levelChange, delta != 0 {
            let targetLevel = max(1, min(40, oldLevel + delta))
            if targetLevel != oldLevel {
                profile.currentLevel = targetLevel
                newLevel = targetLevel
                let changeLog = LevelChangeLog(
                    fromLevel: oldLevel,
                    toLevel: targetLevel,
                    reason: delta > 0 ? .advancement : .regression,
                    triggeredByRule: decision.ruleId,
                    currentMaxAtTime: score,
                    programVersion: coordinator.program.version
                )
                coordinator.levelChangeRepository.save(changeLog)
            }
        } else {
            newLevel = profile.currentLevel
        }

        // Check if single test beat target milestone and needs confirmation
        if score >= targetMilestone && newLevel == oldLevel && oldLevel < 40 {
            needsConfirmationTest = true
        }

        triggerSuccessHaptic()
        stage = .result

        Task {
            await coordinator.syncNotifications()
        }
    }

    private func triggerSuccessHaptic() {
        let settings = coordinator.settingsRepository.getOrCreateSettings()
        guard settings.hapticsEnabled else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }
}
