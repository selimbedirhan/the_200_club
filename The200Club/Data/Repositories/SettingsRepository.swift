// SettingsRepository.swift
// The200Club
//
// Repository for application settings.
// Settings are a singleton — exactly one instance exists.

import Foundation
import SwiftData

/// Repository for app settings operations.
@MainActor
final class SettingsRepository {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Fetch

    /// Returns the current settings, creating defaults if none exist.
    func getOrCreateSettings() -> AppSettings {
        if let existing = fetchSettings() {
            return existing
        }
        let settings = AppSettings()
        modelContext.insert(settings)
        return settings
    }

    /// Fetches the existing settings, or nil if none exist.
    func fetchSettings() -> AppSettings? {
        let descriptor = FetchDescriptor<AppSettings>()
        return try? modelContext.fetch(descriptor).first
    }

    // MARK: - Update

    /// Updates the appearance mode.
    func updateAppearance(mode: String, for settings: AppSettings) {
        settings.appearanceMode = mode
        settings.updatedAt = Date()
    }

    /// Updates the theme.
    func updateTheme(id: String, for settings: AppSettings) {
        settings.themeId = id
        settings.updatedAt = Date()
    }

    /// Updates the preferred language.
    func updateLanguage(_ languageCode: String?, for settings: AppSettings) {
        settings.preferredLanguage = languageCode
        settings.updatedAt = Date()
    }

    /// Updates notification preferences.
    func updateNotifications(
        dailyReminder: Bool,
        milestoneNotifications: Bool,
        restDayReminders: Bool,
        for settings: AppSettings
    ) {
        settings.dailyReminderEnabled = dailyReminder
        settings.milestoneNotificationsEnabled = milestoneNotifications
        settings.restDayRemindersEnabled = restDayReminders
        settings.updatedAt = Date()
    }

    /// Updates workout preferences.
    func updateWorkoutPreferences(
        haptics: Bool,
        keepScreenOn: Bool,
        showRestTimer: Bool,
        autoStartRestTimer: Bool,
        for settings: AppSettings
    ) {
        settings.hapticsEnabled = haptics
        settings.keepScreenOnDuringWorkout = keepScreenOn
        settings.showRestTimer = showRestTimer
        settings.autoStartRestTimer = autoStartRestTimer
        settings.updatedAt = Date()
    }

    /// Marks that notification permission has been requested.
    func markNotificationPermissionRequested(for settings: AppSettings) {
        settings.notificationPermissionRequested = true
        settings.updatedAt = Date()
    }
}
