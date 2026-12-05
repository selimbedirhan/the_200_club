// AppSettings.swift
// The200Club
//
// SwiftData model for application-wide settings.
// A single instance exists; created on first launch.

import Foundation
import SwiftData

@Model
final class AppSettings {

    // MARK: - Appearance

    /// The selected color theme identifier.
    /// Default: "pushup" (the push-up color palette).
    var themeId: String

    /// User's appearance preference.
    /// Values: "system", "light", "dark"
    var appearanceMode: String

    // MARK: - Localization

    /// User's preferred language code (e.g., "en", "tr").
    /// When set, overrides the system language for in-app content.
    var preferredLanguage: String?

    // MARK: - Notifications

    /// Whether daily reminders are enabled.
    var dailyReminderEnabled: Bool

    /// Whether milestone celebration notifications are enabled.
    var milestoneNotificationsEnabled: Bool

    /// Whether rest day reminders are enabled.
    var restDayRemindersEnabled: Bool

    // MARK: - Workout

    /// Whether haptic feedback is enabled during workouts.
    var hapticsEnabled: Bool

    /// Whether the screen should stay on during workouts.
    var keepScreenOnDuringWorkout: Bool

    /// Whether to show the rest timer between sets.
    var showRestTimer: Bool

    /// Whether to auto-start the rest timer after completing a set.
    var autoStartRestTimer: Bool

    // MARK: - Privacy

    /// Whether the app has asked for notification permission.
    var notificationPermissionRequested: Bool

    // MARK: - Metadata

    /// Date these settings were last modified.
    var updatedAt: Date

    // MARK: - Initialization

    init() {
        self.themeId = "pushup"
        self.appearanceMode = "system"
        self.preferredLanguage = nil
        self.dailyReminderEnabled = false
        self.milestoneNotificationsEnabled = true
        self.restDayRemindersEnabled = false
        self.hapticsEnabled = true
        self.keepScreenOnDuringWorkout = true
        self.showRestTimer = true
        self.autoStartRestTimer = true
        self.notificationPermissionRequested = false
        self.updatedAt = Date()
    }
}
