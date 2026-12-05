// AccessibilityID.swift
// The200Club
//
// Centralized accessibility identifiers used by both the app UI
// and the XCUITest suite so tests remain stable across localizations
// (English and Turkish).

import Foundation

enum AccessibilityID {

    enum Onboarding {
        static let nextButton = "onboarding.next"
        static let backButton = "onboarding.back"
        static let getStartedButton = "onboarding.getStarted"
        static let maxInputField = "onboarding.maxInput"
        static let reminderToggle = "onboarding.reminderToggle"
    }

    enum Tabs {
        static let home = "tab.home"
        static let calendar = "tab.calendar"
        static let progress = "tab.progress"
        static let profile = "tab.profile"
    }

    enum Home {
        static let startWorkoutButton = "home.startWorkout"
        static let testMyMaxButton = "home.testMyMax"
        static let final200Button = "home.final200"
    }

    enum Readiness {
        static let continueButton = "readiness.continue"
        static let restButton = "readiness.rest"
        static let illnessToggle = "readiness.illnessToggle"
    }

    enum Workout {
        static let beginMainWorkButton = "workout.beginMainWork"
        static let skipWarmupButton = "workout.skipWarmup"
        static let completeSetButton = "workout.completeSet"
        static let skipSetButton = "workout.skipSet"
        static let skipRestButton = "workout.skipRest"
        static let saveWorkoutButton = "workout.saveWorkout"
        static let cancelButton = "workout.cancel"
    }

    enum Test {
        static let continueButton = "test.continue"
        static let startAttemptButton = "test.startAttempt"
        static let skipRampUpButton = "test.skipRampUp"
        static let repsInputField = "test.repsInput"
        static let submitButton = "test.submit"
        static let doneButton = "test.done"
    }

    enum Calendar {
        static let previousMonthButton = "calendar.previousMonth"
        static let nextMonthButton = "calendar.nextMonth"
        static let todayButton = "calendar.today"
    }

    enum Profile {
        static let settingsButton = "profile.settings"
        static let saveButton = "profile.save"
        static let adjustLevelButton = "profile.adjustLevel"
    }

    enum Settings {
        static let appearancePicker = "settings.appearance"
        static let languagePicker = "settings.language"
        static let resetDataButton = "settings.resetData"
    }
}
