// UserProfileRepository.swift
// The200Club
//
// Repository for accessing and modifying the user profile.
// Encapsulates SwiftData queries and provides a clean interface
// for the rest of the app.
//
// The user profile is a singleton — there's always exactly one.

import Foundation
import SwiftData

/// Repository for user profile operations.
@MainActor
final class UserProfileRepository {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Fetch

    /// Returns the current user profile, creating one if none exists.
    func getOrCreateProfile(programVersion: String) -> UserProfile {
        if let existing = fetchProfile() {
            return existing
        }
        let profile = UserProfile(programVersion: programVersion)
        modelContext.insert(profile)
        return profile
    }

    /// Fetches the existing user profile, or nil if none exists.
    func fetchProfile() -> UserProfile? {
        let descriptor = FetchDescriptor<UserProfile>()
        return try? modelContext.fetch(descriptor).first
    }

    // MARK: - Update

    /// Updates the user's current max and recalculates derived values.
    func updateMax(_ newMax: Int, for profile: UserProfile) {
        profile.updateMax(newMax)
    }

    /// Updates the user's preferred training schedule.
    func updateSchedule(
        trainingDays: [Int],
        reminderTimeMinutes: Int,
        for profile: UserProfile
    ) {
        profile.preferredTrainingDays = trainingDays.sorted()
        profile.reminderTimeMinutes = reminderTimeMinutes
        profile.updatedAt = Date()
    }

    /// Updates body measurements.
    func updateMeasurements(
        heightCm: Double?,
        weightKg: Double?,
        for profile: UserProfile
    ) {
        profile.heightCm = heightCm
        profile.weightKg = weightKg
        profile.updatedAt = Date()
    }

    /// Marks onboarding as complete.
    func completeOnboarding(for profile: UserProfile) {
        profile.onboardingCompleted = true
        profile.updatedAt = Date()
    }

    /// Marks the baseline test as complete.
    func completeBaselineTest(for profile: UserProfile) {
        profile.baselineTestCompleted = true
        profile.updatedAt = Date()
    }

    /// Applies an adaptive decision to the profile state.
    func applyAdaptiveDecision(
        _ output: AdaptiveOutput,
        for profile: UserProfile
    ) {
        profile.activeVolumeMultiplier = output.volumeMultiplier

        if let newLevel = output.newLevel {
            profile.currentLevel = newLevel
        }

        if output.decision == .deload {
            profile.isInDeload = true
            if let days = output.durationDays {
                profile.deloadEndDate = Calendar.current.date(
                    byAdding: .day, value: days, to: Date()
                )
            }
            profile.deloadsInLast56Days += 1
        }

        if let suspended = output.pushupSuspendedDays, suspended > 0 {
            profile.pushupsSuspended = true
            profile.suspensionEndDate = Calendar.current.date(
                byAdding: .day, value: suspended, to: Date()
            )
        }

        if let offset = output.volumeOffsetPercent {
            profile.stagnationOffsetPercent = min(
                0.06,
                profile.stagnationOffsetPercent + offset
            )
        }

        if let resume = output.resumeMultiplier {
            profile.activeVolumeMultiplier = resume
        }

        profile.updatedAt = Date()
    }

    /// Starts a new training cycle.
    func startNewCycle(for profile: UserProfile) {
        profile.cycleStartDate = Date()
        profile.cycleWeekIndex = 0
        profile.updatedAt = Date()
    }

    /// Advances to the next week in the current cycle.
    func advanceCycleWeek(for profile: UserProfile) {
        profile.cycleWeekIndex += 1
        profile.updatedAt = Date()
    }

    /// Clears deload state.
    func clearDeload(for profile: UserProfile) {
        profile.isInDeload = false
        profile.deloadEndDate = nil
        profile.activeVolumeMultiplier = 1.0
        profile.updatedAt = Date()
    }

    /// Clears push-up suspension.
    func clearSuspension(for profile: UserProfile) {
        profile.pushupsSuspended = false
        profile.suspensionEndDate = nil
        profile.updatedAt = Date()
    }
}
