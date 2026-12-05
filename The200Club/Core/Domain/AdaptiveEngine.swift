// AdaptiveEngine.swift
// The200Club
//
// Implementation of the 17-rule adaptive training algorithm.
// Rules are evaluated in strict precedence order (R01–R17); first match wins.
//
// Source of truth: pushup200_program.json — adaptive_algorithm
//
// Safety rules (R01–R05) have absolute priority and cannot be
// overridden by the UI or any other logic.
//
// All functions are pure: (AdaptiveInput) → AdaptiveOutput.
// No side effects, no persistence, no UI dependencies.

import Foundation

// MARK: - Input

/// All inputs required by the adaptive algorithm.
///
/// This struct collects the user's current state from various sources
/// (test results, check-ins, workout logs) into a single input for
/// the decision engine.
struct AdaptiveInput: Sendable {
    // Level and performance
    let currentLevel: Int
    let currentMax: Int
    let previousMax: Int
    let bestMax: Int
    let targetMilestone: Int

    // Test state
    let newTestAvailable: Bool
    let latestTwoValidTests: [Int]
    let daysBetweenLatestTwoTests: Int?

    // Session metrics
    let sessionRPEAverage: Double
    let rirAverageKeySets: Double

    // Pain
    let painMax: Int
    let painNextDayMax: Int
    let painDaysGE4: Int
    let painSessionsConsecutive3To4: Int

    // Fatigue and recovery
    let fatigueScore: Int
    let fatigueScorePrev: Int
    let recoveryScore: Int
    let recoveryScoreLowDaysConsecutive: Int
    let sleepHoursAvg7d: Double

    // Compliance
    let completedSessions: Int
    let plannedSessions: Int
    let daysSinceLastSession: Int

    // Trend
    let testsSinceBest: Int
    let consecutiveSubstantialDrops: Int

    // Flags
    let illnessFlag: Bool
    let redFlags: [String]

    // Level-specific parameters (from ProgramLevel)
    let maxLevelJump: Int
    let confirmationTestsRequired: Int
    let minCompletionRatio14D: Double
    let maxPainScore: Int
    let maxFatigueScore: Int
    let minRecoveryScore: Int
    let maxAvgSessionRPE: Double
}

// MARK: - Output

/// The decision produced by the adaptive algorithm.
struct AdaptiveOutput: Sendable, Equatable {
    /// The adaptive decision.
    let decision: AdaptiveDecision

    /// Which rule produced this decision (e.g., "R01", "R17", "DEFAULT").
    let ruleId: String

    /// Volume multiplier to apply (1.0 = no change).
    let volumeMultiplier: Double

    /// Duration in days for deload/suspension periods.
    let durationDays: Int?

    /// Minimum RIR override during deload.
    let minRIR: Int?

    /// Days of push-up suspension (R03/R05).
    let pushupSuspendedDays: Int?

    /// Schedule a retest in this many days.
    let retestInDays: Int?

    /// New level to assign (advancement or reassignment).
    let newLevel: Int?

    /// Level change value (e.g., -1 for regression).
    let levelChange: Int?

    /// Volume offset percent adjustment.
    let volumeOffsetPercent: Double?

    /// Schedule a confirmation test in this many days.
    let confirmTestInDays: Int?

    /// Resume training multiplier after illness.
    let resumeMultiplier: Double?

    /// Whether to remove the painful variation.
    let removePainfulVariation: Bool

    /// Human-readable note about the decision.
    let note: String?
}

// MARK: - Engine

/// The adaptive training decision engine.
///
/// Evaluates 17 rules in strict precedence order. The first rule whose
/// conditions are met produces the output. If no rule matches, the
/// default decision (STAY) is returned.
///
/// Safety rules (R01–R05) always take priority over performance rules.
enum AdaptiveEngine {

    /// Evaluates the adaptive algorithm and returns a decision.
    ///
    /// - Parameter input: The complete user state.
    /// - Returns: The adaptive decision with all applicable modifiers.
    static func evaluate(_ input: AdaptiveInput) -> AdaptiveOutput {
        // Compute derived values
        let derived = DerivedValues(input: input)

        // Evaluate rules in precedence order
        // Safety rules — R01 through R05
        if let result = evaluateR01(input) { return result }
        if let result = evaluateR02(input) { return result }
        if let result = evaluateR03(input) { return result }
        if let result = evaluateR04(input) { return result }
        if let result = evaluateR05(input) { return result }

        // Gap rules — R06 through R08
        if let result = evaluateR06(input) { return result }
        if let result = evaluateR07(input) { return result }
        if let result = evaluateR08(input) { return result }

        // Recovery rules — R09
        if let result = evaluateR09(input, derived: derived) { return result }

        // Performance rules — R10 through R12
        if let result = evaluateR10(input, derived: derived) { return result }
        if let result = evaluateR11(input, derived: derived) { return result }
        if let result = evaluateR12(input, derived: derived) { return result }

        // Compliance rule — R13
        if let result = evaluateR13(derived: derived) { return result }

        // Fatigue rule — R14
        if let result = evaluateR14(input) { return result }

        // Stagnation rules — R15, R16
        if let result = evaluateR15(input, derived: derived) { return result }
        if let result = evaluateR16(input, derived: derived) { return result }

        // Advancement rule — R17
        if let result = evaluateR17(input, derived: derived) { return result }

        // Default: STAY
        return defaultOutput()
    }
}

// MARK: - Derived Values

private struct DerivedValues {
    let completionRatio: Double
    let dropAbs: Int
    let slightDropAbs: Int
    let substantialDropAbs: Int
    let severeDropAbs: Int
    let confirmedMax: Int?
    let recoveryPoor: Bool
    let recoveryGood: Bool

    init(input: AdaptiveInput) {
        completionRatio = input.plannedSessions > 0
            ? Double(input.completedSessions) / Double(input.plannedSessions)
            : 1.0

        dropAbs = input.previousMax - input.currentMax
        slightDropAbs = max(2, Int(ceil(0.05 * Double(input.previousMax))))
        substantialDropAbs = max(3, Int(ceil(0.10 * Double(input.previousMax))))
        severeDropAbs = max(5, Int(ceil(0.20 * Double(input.previousMax))))

        confirmedMax = LevelCalculator.confirmedMax(fromLatestTests: input.latestTwoValidTests)

        recoveryPoor = input.recoveryScore <= 4 || input.fatigueScore >= 7
        recoveryGood = input.recoveryScore >= 6 && input.fatigueScore <= 5
    }
}

// MARK: - Rule Implementations

private extension AdaptiveEngine {

    // R01: Red flags → STOP
    static func evaluateR01(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard !input.redFlags.isEmpty else { return nil }
        return makeOutput(decision: .stopAndSeekMedicalEvaluation, ruleId: "R01")
    }

    // R02: Severe pain → STOP
    static func evaluateR02(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.painMax >= 7 || input.painDaysGE4 >= 14 else { return nil }
        return makeOutput(decision: .stopAndSeekMedicalEvaluation, ruleId: "R02")
    }

    // R03: Moderate-high pain → DELOAD (suspend push-ups)
    static func evaluateR03(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.painMax >= 5 || input.painSessionsConsecutive3To4 >= 3 else { return nil }
        return makeOutput(
            decision: .deload, ruleId: "R03",
            volumeMultiplier: 0.0,
            durationDays: 7,
            pushupSuspendedDays: 7,
            retestInDays: 14
        )
    }

    // R04: Mild pain → REDUCE_VOLUME
    static func evaluateR04(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.painMax >= 3 || input.painNextDayMax >= 3 else { return nil }
        return makeOutput(
            decision: .reduceVolume, ruleId: "R04",
            volumeMultiplier: 0.6,
            removePainfulVariation: true
        )
    }

    // R05: Illness → DELOAD
    static func evaluateR05(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.illnessFlag else { return nil }
        return makeOutput(
            decision: .deload, ruleId: "R05",
            durationDays: 7,
            pushupSuspendedDays: 1,
            resumeMultiplier: 0.6
        )
    }

    // R06: Long gap (29+ days) → REDUCE_VOLUME + reassign
    static func evaluateR06(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.daysSinceLastSession >= 29 else { return nil }
        return makeOutput(
            decision: .reduceVolume, ruleId: "R06",
            volumeMultiplier: 0.5,
            retestInDays: 7,
            note: "Long gap — retest to reassign level"
        )
    }

    // R07: Medium gap (15–28 days) → REDUCE_VOLUME
    static func evaluateR07(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.daysSinceLastSession >= 15 else { return nil }
        return makeOutput(
            decision: .reduceVolume, ruleId: "R07",
            volumeMultiplier: 0.7,
            retestInDays: 14
        )
    }

    // R08: Short gap (8–14 days) → REPEAT_WEEK
    static func evaluateR08(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.daysSinceLastSession >= 8 else { return nil }
        return makeOutput(
            decision: .repeatWeek, ruleId: "R08",
            volumeMultiplier: 0.85
        )
    }

    // R09: Persistent fatigue → DELOAD
    static func evaluateR09(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        let persistentFatigue = input.fatigueScore >= 8 && input.fatigueScorePrev >= 8
        let prolongedLowRecovery = input.recoveryScoreLowDaysConsecutive >= 5
        guard persistentFatigue || prolongedLowRecovery else { return nil }
        return makeOutput(
            decision: .deload, ruleId: "R09",
            volumeMultiplier: 0.5,
            durationDays: 7,
            minRIR: 4
        )
    }

    // R10: Severe or repeated drop → DELOAD
    static func evaluateR10(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        guard input.newTestAvailable else { return nil }
        let severeOrRepeated = derived.dropAbs >= derived.severeDropAbs
            || input.consecutiveSubstantialDrops >= 2
        guard severeOrRepeated else { return nil }
        return makeOutput(
            decision: .deload, ruleId: "R10",
            volumeMultiplier: 0.5,
            durationDays: 7,
            minRIR: 4,
            retestInDays: 14,
            levelChange: -1,
            note: "Severe drop — deload then retest; may regress 1 level if retest < 90% of best"
        )
    }

    // R11: Substantial drop → REDUCE_VOLUME
    static func evaluateR11(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        guard input.newTestAvailable else { return nil }
        guard derived.dropAbs >= derived.substantialDropAbs else { return nil }
        return makeOutput(
            decision: .reduceVolume, ruleId: "R11",
            volumeMultiplier: 0.7,
            retestInDays: 7
        )
    }

    // R12: Slight drop + poor recovery → REDUCE_VOLUME
    static func evaluateR12(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        guard input.newTestAvailable else { return nil }
        guard derived.dropAbs >= derived.slightDropAbs, derived.recoveryPoor else { return nil }
        return makeOutput(
            decision: .reduceVolume, ruleId: "R12",
            volumeMultiplier: 0.85
        )
    }

    // R13: Low completion ratio → REPEAT_WEEK
    static func evaluateR13(derived: DerivedValues) -> AdaptiveOutput? {
        guard derived.completionRatio < 0.67 else { return nil }
        return makeOutput(
            decision: .repeatWeek, ruleId: "R13",
            volumeMultiplier: 1.0
        )
    }

    // R14: High fatigue or low recovery → REDUCE_VOLUME
    static func evaluateR14(_ input: AdaptiveInput) -> AdaptiveOutput? {
        guard input.fatigueScore >= 7 || input.recoveryScore <= 4 else { return nil }
        return makeOutput(
            decision: .reduceVolume, ruleId: "R14",
            volumeMultiplier: 0.7,
            note: "High fatigue or low recovery — reduce volume for 2 sessions"
        )
    }

    // R15: Stagnation + poor recovery → DELOAD
    static func evaluateR15(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        guard input.newTestAvailable else { return nil }
        guard input.testsSinceBest >= 3, derived.recoveryPoor else { return nil }
        return makeOutput(
            decision: .deload, ruleId: "R15",
            volumeMultiplier: 0.5,
            durationDays: 7,
            minRIR: 4
        )
    }

    // R16: Stagnation + good recovery → STAY with offset
    static func evaluateR16(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        guard input.newTestAvailable else { return nil }
        guard input.testsSinceBest >= 3, derived.recoveryGood else { return nil }
        return makeOutput(
            decision: .stay, ruleId: "R16",
            volumeOffsetPercent: 0.02,
            note: "Stagnation with good recovery — add overload by percent offset"
        )
    }

    // R17: Advancement
    static func evaluateR17(_ input: AdaptiveInput, derived: DerivedValues) -> AdaptiveOutput? {
        guard input.newTestAvailable else { return nil }
        guard let confirmedMax = derived.confirmedMax else { return nil }
        guard confirmedMax >= input.targetMilestone else { return nil }
        guard derived.completionRatio >= input.minCompletionRatio14D else { return nil }
        guard input.painMax <= input.maxPainScore else { return nil }
        guard input.fatigueScore <= input.maxFatigueScore else { return nil }
        guard input.recoveryScore >= input.minRecoveryScore else { return nil }
        guard input.sessionRPEAverage <= input.maxAvgSessionRPE else { return nil }

        // Check confirmation tests
        guard input.latestTwoValidTests.count >= input.confirmationTestsRequired else { return nil }
        if let daysBetween = input.daysBetweenLatestTwoTests {
            // The two tests must be far enough apart
            let minDays = input.confirmationTestsRequired > 1 ? 5 : 0
            guard daysBetween >= minDays else { return nil }
        }

        let newLevel = LevelCalculator.advancementLevel(
            currentLevel: input.currentLevel,
            confirmedMax: confirmedMax,
            maxLevelJump: input.maxLevelJump
        )

        return makeOutput(
            decision: .advance, ruleId: "R17",
            newLevel: newLevel
        )
    }

    // DEFAULT: STAY
    static func defaultOutput() -> AdaptiveOutput {
        makeOutput(decision: .stay, ruleId: "DEFAULT")
    }

    // MARK: - Output Builder

    static func makeOutput(
        decision: AdaptiveDecision,
        ruleId: String,
        volumeMultiplier: Double = 1.0,
        durationDays: Int? = nil,
        minRIR: Int? = nil,
        pushupSuspendedDays: Int? = nil,
        retestInDays: Int? = nil,
        newLevel: Int? = nil,
        levelChange: Int? = nil,
        volumeOffsetPercent: Double? = nil,
        confirmTestInDays: Int? = nil,
        resumeMultiplier: Double? = nil,
        removePainfulVariation: Bool = false,
        note: String? = nil
    ) -> AdaptiveOutput {
        AdaptiveOutput(
            decision: decision,
            ruleId: ruleId,
            volumeMultiplier: volumeMultiplier,
            durationDays: durationDays,
            minRIR: minRIR,
            pushupSuspendedDays: pushupSuspendedDays,
            retestInDays: retestInDays,
            newLevel: newLevel,
            levelChange: levelChange,
            volumeOffsetPercent: volumeOffsetPercent,
            confirmTestInDays: confirmTestInDays,
            resumeMultiplier: resumeMultiplier,
            removePainfulVariation: removePainfulVariation,
            note: note
        )
    }
}
