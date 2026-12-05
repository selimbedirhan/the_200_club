// UserProfile.swift
// The200Club
//
// SwiftData model for the user's profile and training preferences.
// A single instance exists per user (the app doesn't require accounts).
//
// This model stores mutable user state that changes over time.
// The program definition (levels, sessions, rules) is NOT stored here —
// it's loaded from the bundled JSON at launch.

import Foundation
import SwiftData

@Model
final class UserProfile {

    // MARK: - Identity

    /// User's display name (optional — the app doesn't require it).
    var displayName: String

    // MARK: - Training State

    /// The user's current tested maximum push-up count.
    var currentMax: Int

    /// The user's all-time best tested maximum.
    var bestMax: Int

    /// The user's current level (1–40), derived from currentMax.
    /// Stored for quick access; recalculated after each test.
    var currentLevel: Int

    /// Whether the user has completed the onboarding flow.
    var onboardingCompleted: Bool

    /// Whether the user has completed the baseline test.
    var baselineTestCompleted: Bool

    // MARK: - Schedule Preferences

    /// Preferred training days of the week (1=Monday through 7=Sunday).
    /// Stored as a sorted array of day numbers.
    var preferredTrainingDays: [Int]

    /// Preferred reminder time as minutes since midnight (e.g., 480 = 8:00 AM).
    var reminderTimeMinutes: Int

    /// Whether local notifications are enabled.
    var notificationsEnabled: Bool

    // MARK: - Cycle Tracking

    /// Start date of the current training cycle.
    var cycleStartDate: Date?

    /// Current week index within the cycle (zero-based).
    var cycleWeekIndex: Int

    /// Accumulated stagnation offset percent (0.0 to 0.06).
    var stagnationOffsetPercent: Double

    /// Number of tests since the user last set a new best max.
    var testsSinceBest: Int

    /// Number of consecutive substantial test drops.
    var consecutiveSubstantialDrops: Int

    // MARK: - Recovery State

    /// Whether the user is currently in a deload period.
    var isInDeload: Bool

    /// End date of the current deload period (nil if not in deload).
    var deloadEndDate: Date?

    /// Current volume multiplier override from adaptive decisions.
    var activeVolumeMultiplier: Double

    /// Number of deloads in the last 56 days.
    var deloadsInLast56Days: Int

    /// Whether push-up training is currently suspended (pain/illness).
    var pushupsSuspended: Bool

    /// Date when push-up suspension ends.
    var suspensionEndDate: Date?

    // MARK: - Measurements

    /// User's height in centimeters (optional).
    var heightCm: Double?

    /// User's body weight in kilograms (optional).
    var weightKg: Double?

    // MARK: - Metadata

    /// Date the profile was created.
    var createdAt: Date

    /// Date the profile was last modified.
    var updatedAt: Date

    /// Program version the user is currently using.
    var programVersion: String

    // MARK: - Initialization

    init(
        displayName: String = "",
        currentMax: Int = 0,
        programVersion: String = ""
    ) {
        self.displayName = displayName
        self.currentMax = currentMax
        self.bestMax = currentMax
        self.currentLevel = LevelCalculator.level(forCurrentMax: currentMax)
        self.onboardingCompleted = false
        self.baselineTestCompleted = false
        self.preferredTrainingDays = [1, 3, 5] // Mon, Wed, Fri default
        self.reminderTimeMinutes = 540 // 9:00 AM default
        self.notificationsEnabled = false
        self.cycleStartDate = nil
        self.cycleWeekIndex = 0
        self.stagnationOffsetPercent = 0
        self.testsSinceBest = 0
        self.consecutiveSubstantialDrops = 0
        self.isInDeload = false
        self.deloadEndDate = nil
        self.activeVolumeMultiplier = 1.0
        self.deloadsInLast56Days = 0
        self.pushupsSuspended = false
        self.suspensionEndDate = nil
        self.heightCm = nil
        self.weightKg = nil
        self.createdAt = Date()
        self.updatedAt = Date()
        self.programVersion = programVersion
    }

    // MARK: - Convenience

    /// Updates currentMax and recalculates derived values.
    func updateMax(_ newMax: Int) {
        currentMax = newMax
        currentLevel = LevelCalculator.level(forCurrentMax: newMax)
        if newMax > bestMax {
            bestMax = newMax
            testsSinceBest = 0
            consecutiveSubstantialDrops = 0
            stagnationOffsetPercent = 0
        } else {
            testsSinceBest += 1
        }
        updatedAt = Date()
    }
}
