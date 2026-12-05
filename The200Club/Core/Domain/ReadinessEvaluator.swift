// ReadinessEvaluator.swift
// The200Club
//
// Pure functions for evaluating training readiness from daily
// check-in data (pain, fatigue, recovery, sleep).
//
// Readiness gates determine whether the user should train as planned,
// reduce volume, or take a rest day.
//
// Source of truth: pushup200_program.json — safety_rules,
// adaptive_algorithm, levels[].recovery_rule
//
// All functions are pure and independently testable.

import Foundation

/// Training readiness level.
enum ReadinessLevel: Sendable, Equatable, Comparable {
    case high
    case moderate
    case low
    case doNotTrain

    /// A human-readable label for display.
    var label: String {
        switch self {
        case .high: return "Ready"
        case .moderate: return "Moderate"
        case .low: return "Low"
        case .doNotTrain: return "Rest Today"
        }
    }
}

/// Structured warning codes emitted by `ReadinessEvaluator`.
/// Keeps domain logic pure while allowing the Presentation/Localization
/// layer to render locale-specific messages.
enum ReadinessWarningCode: String, Sendable, Equatable {
    case redFlagDetected
    case illnessDetected
    case highPainScore
    case moderateHighPain
    case mildPain
    case veryHighFatigue
    case elevatedFatigueOrLowRecovery
    case lowSleepAverage
}

/// Input for a readiness evaluation.
struct ReadinessInput: Sendable {
    let painScore: Int
    let painNextDayScore: Int
    let fatigueScore: Int
    let recoveryScore: Int
    let sleepHoursLast7DayAvg: Double
    let daysSinceLastSession: Int
    let illnessFlag: Bool
    let redFlags: [String]
}

/// Result of a readiness evaluation.
struct ReadinessResult: Sendable {
    let level: ReadinessLevel
    let volumeMultiplier: Double
    let warnings: [String]
    let warningCodes: [ReadinessWarningCode]
    let shouldSkipSession: Bool
}

/// Pure functions for evaluating training readiness.
enum ReadinessEvaluator {

    /// Evaluates training readiness from check-in data.
    ///
    /// - Parameter input: The check-in data.
    /// - Returns: Readiness level with volume recommendation.
    static func evaluate(_ input: ReadinessInput) -> ReadinessResult {
        var warnings: [String] = []
        var codes: [ReadinessWarningCode] = []

        // Red flags → DO NOT TRAIN
        if !input.redFlags.isEmpty {
            return ReadinessResult(
                level: .doNotTrain,
                volumeMultiplier: 0,
                warnings: ["Medical red flag detected — stop and seek evaluation"],
                warningCodes: [.redFlagDetected],
                shouldSkipSession: true
            )
        }

        // Illness → DO NOT TRAIN
        if input.illnessFlag {
            return ReadinessResult(
                level: .doNotTrain,
                volumeMultiplier: 0,
                warnings: ["Illness detected — rest until symptom-free"],
                warningCodes: [.illnessDetected],
                shouldSkipSession: true
            )
        }

        // Severe pain → DO NOT TRAIN
        if input.painScore >= 7 {
            return ReadinessResult(
                level: .doNotTrain,
                volumeMultiplier: 0,
                warnings: ["High pain score — stop and seek medical evaluation"],
                warningCodes: [.highPainScore],
                shouldSkipSession: true
            )
        }

        // Moderate pain → LOW readiness
        if input.painScore >= 5 {
            return ReadinessResult(
                level: .low,
                volumeMultiplier: 0,
                warnings: ["Moderate-high pain — suspend push-up training for 7 days"],
                warningCodes: [.moderateHighPain],
                shouldSkipSession: true
            )
        }

        // Mild pain → reduced volume
        if input.painScore >= 3 || input.painNextDayScore >= 3 {
            warnings.append("Mild pain — reduce volume and remove painful variations")
            codes.append(.mildPain)
            return ReadinessResult(
                level: .low,
                volumeMultiplier: 0.6,
                warnings: warnings,
                warningCodes: codes,
                shouldSkipSession: false
            )
        }

        // High fatigue + poor recovery
        if input.fatigueScore >= 8 {
            warnings.append("Very high fatigue — consider a deload")
            codes.append(.veryHighFatigue)
            return ReadinessResult(
                level: .low,
                volumeMultiplier: 0.5,
                warnings: warnings,
                warningCodes: codes,
                shouldSkipSession: false
            )
        }

        // Moderate fatigue or low recovery
        if input.fatigueScore >= 7 || input.recoveryScore <= 4 {
            warnings.append("Elevated fatigue or low recovery — reduced volume recommended")
            codes.append(.elevatedFatigueOrLowRecovery)
            return ReadinessResult(
                level: .moderate,
                volumeMultiplier: 0.7,
                warnings: warnings,
                warningCodes: codes,
                shouldSkipSession: false
            )
        }

        // Sleep warning
        if input.sleepHoursLast7DayAvg < 6.0 {
            warnings.append("Low sleep average — recovery may be compromised")
            codes.append(.lowSleepAverage)
        }

        // Good recovery
        if input.recoveryScore >= 7 && input.fatigueScore <= 3 {
            return ReadinessResult(
                level: .high,
                volumeMultiplier: 1.0,
                warnings: warnings,
                warningCodes: codes,
                shouldSkipSession: false
            )
        }

        // Default: moderate readiness
        return ReadinessResult(
            level: .moderate,
            volumeMultiplier: 1.0,
            warnings: warnings,
            warningCodes: codes,
            shouldSkipSession: false
        )
    }
}
