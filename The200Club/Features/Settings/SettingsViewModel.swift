// SettingsViewModel.swift
// The200Club
//
// View model for Settings:
//   - Appearance mode (system / light / dark)
//   - Preferred language (system / en / tr)
//   - Notification preferences & daily reminder time
//   - Workout preferences (haptics, keep screen on, timers)
//   - Preferred training days
//   - Reset all local data

import SwiftUI
import SwiftData

@MainActor
@Observable
final class SettingsViewModel {

    // MARK: - Appearance & Language

    var appearanceMode: String = "system" {
        didSet { saveAppearance() }
    }

    var languageSelection: String = "system" {
        didSet { saveLanguage() }
    }

    // MARK: - Notifications

    var dailyReminderEnabled: Bool = false {
        didSet { saveNotifications() }
    }

    var milestoneNotificationsEnabled: Bool = true {
        didSet { saveNotifications() }
    }

    var restDayRemindersEnabled: Bool = false {
        didSet { saveNotifications() }
    }

    var reminderTime: Date = Date() {
        didSet { saveSchedule() }
    }

    // MARK: - Workout Preferences

    var hapticsEnabled: Bool = true {
        didSet { saveWorkoutPreferences() }
    }

    var keepScreenOnDuringWorkout: Bool = true {
        didSet { saveWorkoutPreferences() }
    }

    var showRestTimer: Bool = true {
        didSet { saveWorkoutPreferences() }
    }

    var autoStartRestTimer: Bool = true {
        didSet { saveWorkoutPreferences() }
    }

    // MARK: - Schedule

    var selectedTrainingDays: Set<Int> = [1, 3, 5] {
        didSet { saveSchedule() }
    }

    // MARK: - Metadata

    let programVersion: String
    let appVersion: String

    private var isLoading = false
    private let coordinator: AppCoordinator

    // MARK: - Init

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        self.programVersion = coordinator.program.version
        self.appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        load()
    }

    // MARK: - Load

    private func load() {
        isLoading = true
        defer { isLoading = false }

        let settings = coordinator.settingsRepository.getOrCreateSettings()
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )

        appearanceMode = settings.appearanceMode
        languageSelection = settings.preferredLanguage ?? "system"
        dailyReminderEnabled = settings.dailyReminderEnabled
        milestoneNotificationsEnabled = settings.milestoneNotificationsEnabled
        restDayRemindersEnabled = settings.restDayRemindersEnabled
        hapticsEnabled = settings.hapticsEnabled
        keepScreenOnDuringWorkout = settings.keepScreenOnDuringWorkout
        showRestTimer = settings.showRestTimer
        autoStartRestTimer = settings.autoStartRestTimer
        selectedTrainingDays = Set(profile.preferredTrainingDays)

        let hours = profile.reminderTimeMinutes / 60
        let mins = profile.reminderTimeMinutes % 60
        reminderTime = Calendar.current.date(
            from: DateComponents(hour: hours, minute: mins)
        ) ?? Date()
    }

    // MARK: - Persistence Helpers

    private func saveAppearance() {
        guard !isLoading else { return }
        let settings = coordinator.settingsRepository.getOrCreateSettings()
        coordinator.settingsRepository.updateAppearance(mode: appearanceMode, for: settings)
        coordinator.syncFromSettings(settings)
    }

    private func saveLanguage() {
        guard !isLoading else { return }
        let settings = coordinator.settingsRepository.getOrCreateSettings()
        let code: String? = languageSelection == "system" ? nil : languageSelection
        coordinator.settingsRepository.updateLanguage(code, for: settings)
        coordinator.syncFromSettings(settings)
    }

    private func saveNotifications() {
        guard !isLoading else { return }
        let settings = coordinator.settingsRepository.getOrCreateSettings()
        coordinator.settingsRepository.updateNotifications(
            dailyReminder: dailyReminderEnabled,
            milestoneNotifications: milestoneNotificationsEnabled,
            restDayReminders: restDayRemindersEnabled,
            for: settings
        )
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        profile.notificationsEnabled = dailyReminderEnabled
        profile.updatedAt = Date()

        Task {
            if dailyReminderEnabled {
                await coordinator.notificationService.requestPermissionIfNeeded(settings: settings)
            }
            await coordinator.syncNotifications()
        }
    }

    private func saveWorkoutPreferences() {
        guard !isLoading else { return }
        let settings = coordinator.settingsRepository.getOrCreateSettings()
        coordinator.settingsRepository.updateWorkoutPreferences(
            haptics: hapticsEnabled,
            keepScreenOn: keepScreenOnDuringWorkout,
            showRestTimer: showRestTimer,
            autoStartRestTimer: autoStartRestTimer,
            for: settings
        )
    }

    private func saveSchedule() {
        guard !isLoading else { return }
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let minutes = (comps.hour ?? 9) * 60 + (comps.minute ?? 0)
        coordinator.profileRepository.updateSchedule(
            trainingDays: Array(selectedTrainingDays).sorted(),
            reminderTimeMinutes: minutes,
            for: profile
        )

        Task {
            await coordinator.syncNotifications()
        }
    }

    // MARK: - Reset All Data

    func resetAllData() {
        let context = coordinator.modelContext

        try? context.delete(model: WorkoutLog.self)
        try? context.delete(model: TestResultLog.self)
        try? context.delete(model: CheckInLog.self)
        try? context.delete(model: LevelChangeLog.self)
        try? context.delete(model: UserProfile.self)
        try? context.delete(model: AppSettings.self)
        try? context.save()

        let freshSettings = coordinator.settingsRepository.getOrCreateSettings()
        coordinator.syncFromSettings(freshSettings)
        coordinator.showOnboarding = true

        Task {
            await coordinator.notificationService.cancelAllNotifications()
        }
    }
}
