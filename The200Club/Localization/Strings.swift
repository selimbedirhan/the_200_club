// Strings.swift
// The200Club
//
// Type-safe access to all user-facing strings in the app.
//
// Architecture:
//   - Every user-facing string goes through this enum.
//   - No SwiftUI View or ViewModel may contain a hardcoded user-facing string.
//   - Keys use dot-notation matching the feature/context (e.g., "home.title").
//   - English defaults are provided via `defaultValue:` so the app works
//     even without the .xcstrings file loaded.
//   - Translations live in Localizable.xcstrings (en + tr).
//   - To add a new string: (1) add a property here, (2) add the entry
//     to Localizable.xcstrings with translations.
//
// Pluralization:
//   Simple cases use interpolation. For complex plural rules, use the
//   .xcstrings "variations > plural" feature (added per-string as needed).
//
// Why `static var` instead of `static let`:
//   Computed properties re-evaluate on every access, respecting the
//   current locale. This matters if the user changes language in-app
//   without restarting. The overhead is negligible (locale lookup is cached
//   by Foundation).

import Foundation
import Observation

/// Manages active language resolution for in-app EN/TR/System switching.
///
/// Rules:
/// - Explicit `"en"` or `"tr"` overrides the device language immediately.
/// - `nil` (System Default) uses the device primary language if it is `"tr"`
///   or `"en"`, and falls back to `"en"` for any other system language.
@Observable
final class AppLocalization: @unchecked Sendable {

    static let shared = AppLocalization()

    /// Explicit language override (`nil` = System Default, `"en"`, or `"tr"`).
    var preferredLanguage: String? = nil

    private init() {}

    /// Resolved two-letter language code (`"en"` or `"tr"`).
    var effectiveLanguageCode: String {
        if let override = preferredLanguage, override == "en" || override == "tr" {
            return override
        }
        if let primary = Locale.preferredLanguages.first?.lowercased(), primary.hasPrefix("tr") {
            return "tr"
        }
        return "en"
    }

    /// Resolved Locale matching `effectiveLanguageCode`.
    var effectiveLocale: Locale {
        Locale(identifier: effectiveLanguageCode)
    }
}

// swiftlint:disable type_body_length file_length

enum Strings {

    /// Looks up a localized string for the active in-app language (`en` or `tr`).
    private static func tr(_ key: StaticString, defaultValue: String.LocalizationValue) -> String {
        let langCode = AppLocalization.shared.effectiveLanguageCode
        let locale = AppLocalization.shared.effectiveLocale

        if let lprojPath = Bundle.main.path(forResource: langCode, ofType: "lproj"),
           let lprojBundle = Bundle(path: lprojPath) {
            let keyString = "\(key)"
            let candidate = lprojBundle.localizedString(forKey: keyString, value: nil, table: nil)
            if candidate != keyString {
                return candidate
            }
        }

        return String(
            localized: key,
            defaultValue: defaultValue,
            table: nil,
            bundle: .main,
            locale: locale,
            comment: ""
        )
    }

    // MARK: - App

    enum App {
        static var name: String {
            tr("app.name", defaultValue: "The 200 Club")
        }
        static var tagline: String {
            tr("app.tagline", defaultValue: "Your journey to 200 push-ups")
        }
    }

    // MARK: - Tab Bar

    enum Tab {
        static var home: String {
            tr("tab.home", defaultValue: "Home")
        }
        static var calendar: String {
            tr("tab.calendar", defaultValue: "Calendar")
        }
        static var progress: String {
            tr("tab.progress", defaultValue: "Progress")
        }
        static var profile: String {
            tr("tab.profile", defaultValue: "Profile")
        }
    }

    // MARK: - Onboarding

    enum Onboarding {
        static var welcomeTitle: String {
            tr("onboarding.welcome.title", defaultValue: "Welcome to The 200 Club")
        }
        static var welcomeSubtitle: String {
            tr("onboarding.welcome.subtitle", defaultValue: "Your structured path to 200 strict push-ups")
        }
        static var chooseLanguage: String {
            tr("onboarding.chooseLanguage", defaultValue: "Choose Language")
        }
        static var chooseAppearance: String {
            tr("onboarding.chooseAppearance", defaultValue: "Choose Appearance")
        }
        static var currentLevelTitle: String {
            tr("onboarding.currentLevel.title", defaultValue: "What's your current level?")
        }
        static var currentLevelSubtitle: String {
            tr("onboarding.currentLevel.subtitle", defaultValue: "How many strict push-ups can you do in one set?")
        }
        static var enterYourMax: String {
            tr("onboarding.enterYourMax", defaultValue: "Enter your max")
        }
        static var scheduleTitle: String {
            tr("onboarding.schedule.title", defaultValue: "Training Schedule")
        }
        static var scheduleSubtitle: String {
            tr("onboarding.schedule.subtitle", defaultValue: "Which days do you want to train?")
        }
        static var reminderTitle: String {
            tr("onboarding.reminder.title", defaultValue: "Daily Reminder")
        }
        static var reminderSubtitle: String {
            tr("onboarding.reminder.subtitle", defaultValue: "Set a time to remind you to train")
        }
        static var getStarted: String {
            tr("onboarding.getStarted", defaultValue: "Get Started")
        }
        static var next: String {
            tr("onboarding.next", defaultValue: "Next")
        }
        static var skip: String {
            tr("onboarding.skip", defaultValue: "Skip")
        }
        static var back: String {
            tr("onboarding.back", defaultValue: "Back")
        }
    }

    // MARK: - Home

    enum Home {
        static var title: String {
            tr("home.title", defaultValue: "Today")
        }
        static var goodMorning: String {
            tr("home.goodMorning", defaultValue: "Good morning")
        }
        static var goodAfternoon: String {
            tr("home.goodAfternoon", defaultValue: "Good afternoon")
        }
        static var goodEvening: String {
            tr("home.goodEvening", defaultValue: "Good evening")
        }
        static var welcomeBack: String {
            tr("home.welcomeBack", defaultValue: "Welcome back")
        }
        static func dailyMotivation(targetMilestone: Int, streakWeeks: Int, dayOfYear: Int) -> String {
            let messages: [String] = [
                tr("home.motivation.1", defaultValue: "Every strict rep moves you closer to 200."),
                tr("home.motivation.2", defaultValue: "Consistency beats intensity. Show up today."),
                tr("home.motivation.3", defaultValue: "Strict form first — strength follows naturally."),
                tr("home.motivation.4", defaultValue: "Small steps each session build serious endurance."),
                String(
                    format: tr("home.motivation.target.template", defaultValue: "Next target: %lld strict push-ups. Keep climbing."),
                    targetMilestone
                )
            ]
            if streakWeeks >= 2 {
                let template = tr("home.motivation.streak.template", defaultValue: "%lld-week streak active. Protect the momentum.")
                if dayOfYear.isMultiple(of: 3) {
                    return String(format: template, streakWeeks)
                }
            }
            return messages[abs(dayOfYear) % messages.count]
        }
        static func sessionSummary(level: Int, minutes: Int) -> String {
            let template = tr("home.sessionSummary.minutes.template", defaultValue: "Level %lld · %lld min")
            return String(format: template, level, minutes)
        }
        static func sessionCountSummary(level: Int, count: Int) -> String {
            let template = tr("home.sessionSummary.count.template", defaultValue: "Level %lld · %lld sessions")
            return String(format: template, level, count)
        }
        static var trainingPaused: String {
            tr("home.status.trainingPaused", defaultValue: "Training paused for recovery.")
        }
        static var deloadActive: String {
            tr("home.status.deloadActive", defaultValue: "Deload active — reduced volume.")
        }
        static var startWorkout: String {
            tr("home.startWorkout", defaultValue: "Start Workout")
        }
        static var testMyMax: String {
            tr("home.testMyMax", defaultValue: "Test My Max")
        }
        static var restDay: String {
            tr("home.restDay", defaultValue: "Rest Day")
        }
        static var restDayMessage: String {
            tr("home.restDayMessage", defaultValue: "Recovery is part of the process. Enjoy your rest.")
        }
        static var level: String {
            tr("home.level", defaultValue: "Level")
        }
        static var currentMax: String {
            tr("home.currentMax", defaultValue: "Current Max")
        }
        static var streak: String {
            tr("home.streak", defaultValue: "Streak")
        }
        static var totalWorkouts: String {
            tr("home.totalWorkouts", defaultValue: "Workouts")
        }
        static var phase: String {
            tr("home.phase", defaultValue: "Phase")
        }
        static var nextMilestone: String {
            tr("home.nextMilestone", defaultValue: "Next Milestone")
        }
        static var todaysSession: String {
            tr("home.todaysSession", defaultValue: "Today's Session")
        }
        static var thisWeek: String {
            tr("home.thisWeek", defaultValue: "This Week")
        }
    }

    // MARK: - Workout

    enum Workout {
        static var title: String {
            tr("workout.title", defaultValue: "Workout")
        }
        static var warmUp: String {
            tr("workout.warmUp", defaultValue: "Warm-Up")
        }
        static var mainWork: String {
            tr("workout.mainWork", defaultValue: "Main Work")
        }
        static var coolDown: String {
            tr("workout.coolDown", defaultValue: "Cool Down")
        }
        static var set: String {
            tr("workout.set", defaultValue: "Set")
        }
        static var rest: String {
            tr("workout.rest", defaultValue: "Rest")
        }
        static var completeSet: String {
            tr("workout.completeSet", defaultValue: "Complete Set")
        }
        static var skipSet: String {
            tr("workout.skipSet", defaultValue: "Skip Set")
        }
        static var skipRest: String {
            tr("workout.skipRest", defaultValue: "Skip Rest")
        }
        static var finishWorkout: String {
            tr("workout.finishWorkout", defaultValue: "Finish Workout")
        }
        static var cancelWorkout: String {
            tr("workout.cancelWorkout", defaultValue: "Cancel Workout")
        }
        static var cancelConfirm: String {
            tr("workout.cancelConfirm", defaultValue: "Are you sure you want to cancel this workout? Progress will not be saved.")
        }
        static var summaryTitle: String {
            tr("workout.summary.title", defaultValue: "Workout Complete!")
        }
        static var duration: String {
            tr("workout.duration", defaultValue: "Duration")
        }
        static var totalReps: String {
            tr("workout.totalReps", defaultValue: "Total Reps")
        }
        static var setsCompleted: String {
            tr("workout.setsCompleted", defaultValue: "Sets Completed")
        }
        static var block: String {
            tr("workout.block", defaultValue: "Block")
        }
        static var exercise: String {
            tr("workout.exercise", defaultValue: "Exercise")
        }
        static var beginMainWork: String {
            tr("workout.beginMainWork", defaultValue: "Begin Main Work")
        }
        static var skipWarmup: String {
            tr("workout.skipWarmup", defaultValue: "Skip Warm-Up")
        }
        static var actualReps: String {
            tr("workout.actualReps", defaultValue: "Actual Reps")
        }
        static var sessionRPE: String {
            tr("workout.sessionRPE", defaultValue: "Session Effort (RPE)")
        }
        static var notesPlaceholder: String {
            tr("workout.notesPlaceholder", defaultValue: "Optional notes…")
        }
        static var saveWorkout: String {
            tr("workout.saveWorkout", defaultValue: "Save Workout")
        }
        static var targetRIRLabel: String {
            tr("workout.targetRIR", defaultValue: "Target RIR")
        }
        static var tempoLabel: String {
            tr("workout.tempo", defaultValue: "Tempo")
        }

        static func repsCount(_ count: Int) -> String {
            "\(count) " + tr("workout.repsUnit", defaultValue: "reps")
        }

        static func setsCount(_ count: Int) -> String {
            "\(count) " + tr("workout.setsUnit", defaultValue: "sets")
        }

        static func restSeconds(_ seconds: Int) -> String {
            "\(seconds)" + tr("workout.restSecondsUnit", defaultValue: "s rest")
        }
    }

    // MARK: - Test

    enum Test {
        static var title: String {
            tr("test.title", defaultValue: "Max Test")
        }
        static var manualTitle: String {
            tr("test.manual.title", defaultValue: "Test My Max")
        }
        static var manualSubtitle: String {
            tr("test.manual.subtitle", defaultValue: "Perform as many strict push-ups as you can in one set.")
        }
        static var scheduledTitle: String {
            tr("test.scheduled.title", defaultValue: "Scheduled Test")
        }
        static var scheduledSubtitle: String {
            tr("test.scheduled.subtitle", defaultValue: "It's time to test your progress.")
        }
        static var rampUpSets: String {
            tr("test.rampUpSets", defaultValue: "Ramp-Up Sets")
        }
        static var maxAttempt: String {
            tr("test.maxAttempt", defaultValue: "Max Attempt")
        }
        static var enterResult: String {
            tr("test.enterResult", defaultValue: "Enter your result")
        }
        static var repsCompleted: String {
            tr("test.repsCompleted", defaultValue: "Reps completed")
        }
        static var submitResult: String {
            tr("test.submitResult", defaultValue: "Submit Result")
        }
        static var resultTitle: String {
            tr("test.result.title", defaultValue: "Test Result")
        }
        static var newMax: String {
            tr("test.result.newMax", defaultValue: "New Max!")
        }
        static var keepTraining: String {
            tr("test.result.keepTraining", defaultValue: "Keep training")
        }
        static var previousMax: String {
            tr("test.result.previousMax", defaultValue: "Previous Max")
        }
        static var final200Title: String {
            tr("test.final200.title", defaultValue: "The Final Test")
        }
        static var final200Subtitle: String {
            tr("test.final200.subtitle", defaultValue: "200 strict push-ups in a single session.")
        }
        static var final200Eligible: String {
            tr("test.final200.eligible", defaultValue: "You are eligible for the Final 200 test.")
        }
        static var final200NotEligible: String {
            tr("test.final200.notEligible", defaultValue: "Keep training to unlock the Final 200 test.")
        }
        static var instructions: String {
            tr("test.instructions", defaultValue: "Instructions")
        }
        static var instructionsText: String {
            tr("test.instructions.text", defaultValue: "Perform strict push-ups with full range of motion. Count only clean reps. Stop when you cannot maintain proper form.")
        }
    }

    // MARK: - Calendar

    enum Calendar {
        static var title: String {
            tr("calendar.title", defaultValue: "Calendar")
        }
        static var today: String {
            tr("calendar.today", defaultValue: "Today")
        }
        static var workout: String {
            tr("calendar.workout", defaultValue: "Workout")
        }
        static var rest: String {
            tr("calendar.rest", defaultValue: "Rest")
        }
        static var test: String {
            tr("calendar.test", defaultValue: "Test")
        }
        static var missed: String {
            tr("calendar.missed", defaultValue: "Missed")
        }
        static var noActivity: String {
            tr("calendar.noActivity", defaultValue: "No activity")
        }
        static var dayDetails: String {
            tr("calendar.dayDetails", defaultValue: "Day Details")
        }
    }

    // MARK: - Progress

    enum Progress {
        static var title: String {
            tr("progress.title", defaultValue: "Progress")
        }
        static var overview: String {
            tr("progress.overview", defaultValue: "Overview")
        }
        static var maxOverTime: String {
            tr("progress.maxOverTime", defaultValue: "Max Over Time")
        }
        static var weeklyVolume: String {
            tr("progress.weeklyVolume", defaultValue: "Weekly Volume")
        }
        static var milestones: String {
            tr("progress.milestones", defaultValue: "Milestones")
        }
        static var milestoneReached: String {
            tr("progress.milestoneReached", defaultValue: "Milestone Reached")
        }
        static var testHistory: String {
            tr("progress.testHistory", defaultValue: "Test History")
        }
        static var levelTimeline: String {
            tr("progress.levelTimeline", defaultValue: "Level Timeline")
        }
        static var totalReps: String {
            tr("progress.totalReps", defaultValue: "Total Reps")
        }
        static var totalWorkouts: String {
            tr("progress.totalWorkouts", defaultValue: "Total Workouts")
        }
        static var trainingDays: String {
            tr("progress.trainingDays", defaultValue: "Training Days")
        }
        static var avgRepsPerWorkout: String {
            tr("progress.avgRepsPerWorkout", defaultValue: "Avg Reps/Workout")
        }
        static var currentStreak: String {
            tr("progress.currentStreak", defaultValue: "Current Streak")
        }
        static var longestStreak: String {
            tr("progress.longestStreak", defaultValue: "Longest Streak")
        }
    }

    // MARK: - Profile

    enum Profile {
        static var title: String {
            tr("profile.title", defaultValue: "Profile")
        }
        static var name: String {
            tr("profile.name", defaultValue: "Name")
        }
        static var namePlaceholder: String {
            tr("profile.namePlaceholder", defaultValue: "Your name")
        }
        static var measurements: String {
            tr("profile.measurements", defaultValue: "Measurements")
        }
        static var height: String {
            tr("profile.height", defaultValue: "Height")
        }
        static var weight: String {
            tr("profile.weight", defaultValue: "Weight")
        }
        static var age: String {
            tr("profile.age", defaultValue: "Age")
        }
        static var level: String {
            tr("profile.level", defaultValue: "Level")
        }
        static var phase: String {
            tr("profile.phase", defaultValue: "Phase")
        }
        static var adjustLevel: String {
            tr("profile.adjustLevel", defaultValue: "Adjust Level")
        }
        static var adjustLevelWarning: String {
            tr("profile.adjustLevel.warning", defaultValue: "Manually changing your level will affect your training plan. Are you sure?")
        }
        static var memberSince: String {
            tr("profile.memberSince", defaultValue: "Member Since")
        }
    }

    // MARK: - Settings

    enum Settings {
        static var title: String {
            tr("settings.title", defaultValue: "Settings")
        }
        static var appearance: String {
            tr("settings.appearance", defaultValue: "Appearance")
        }
        static var language: String {
            tr("settings.language", defaultValue: "Language")
        }
        static var notifications: String {
            tr("settings.notifications", defaultValue: "Notifications")
        }
        static var dailyReminder: String {
            tr("settings.dailyReminder", defaultValue: "Daily Reminder")
        }
        static var reminderTime: String {
            tr("settings.reminderTime", defaultValue: "Reminder Time")
        }
        static var milestoneNotifications: String {
            tr("settings.milestoneNotifications", defaultValue: "Milestone Celebrations")
        }
        static var restDayReminders: String {
            tr("settings.restDayReminders", defaultValue: "Rest Day Reminders")
        }
        static var workout: String {
            tr("settings.workout", defaultValue: "Workout")
        }
        static var haptics: String {
            tr("settings.haptics", defaultValue: "Haptic Feedback")
        }
        static var keepScreenOn: String {
            tr("settings.keepScreenOn", defaultValue: "Keep Screen On")
        }
        static var showRestTimer: String {
            tr("settings.showRestTimer", defaultValue: "Show Rest Timer")
        }
        static var autoStartTimer: String {
            tr("settings.autoStartTimer", defaultValue: "Auto-Start Rest Timer")
        }
        static var trainingSchedule: String {
            tr("settings.trainingSchedule", defaultValue: "Training Schedule")
        }
        static var data: String {
            tr("settings.data", defaultValue: "Data")
        }
        static var resetData: String {
            tr("settings.resetData", defaultValue: "Reset All Data")
        }
        static var resetDataWarning: String {
            tr("settings.resetData.warning", defaultValue: "This will permanently delete all your training data, test results, and settings. This action cannot be undone.")
        }
        static var resetDataConfirm: String {
            tr("settings.resetData.confirm", defaultValue: "Reset Everything")
        }
        static var about: String {
            tr("settings.about", defaultValue: "About")
        }
        static var version: String {
            tr("settings.version", defaultValue: "Version")
        }
        static var appearanceSystem: String {
            tr("settings.appearance.system", defaultValue: "System")
        }
        static var appearanceLight: String {
            tr("settings.appearance.light", defaultValue: "Light")
        }
        static var appearanceDark: String {
            tr("settings.appearance.dark", defaultValue: "Dark")
        }
    }

    // MARK: - Readiness Check-In

    enum Readiness {
        static var title: String {
            tr("readiness.title", defaultValue: "How are you feeling?")
        }
        static var painLevel: String {
            tr("readiness.painLevel", defaultValue: "Pain Level")
        }
        static var fatigueLevel: String {
            tr("readiness.fatigueLevel", defaultValue: "Fatigue Level")
        }
        static var sleepQuality: String {
            tr("readiness.sleepQuality", defaultValue: "Sleep Quality")
        }
        static var none: String {
            tr("readiness.none", defaultValue: "None")
        }
        static var mild: String {
            tr("readiness.mild", defaultValue: "Mild")
        }
        static var moderate: String {
            tr("readiness.moderate", defaultValue: "Moderate")
        }
        static var severe: String {
            tr("readiness.severe", defaultValue: "Severe")
        }
        static var good: String {
            tr("readiness.good", defaultValue: "Good")
        }
        static var fair: String {
            tr("readiness.fair", defaultValue: "Fair")
        }
        static var poor: String {
            tr("readiness.poor", defaultValue: "Poor")
        }
        static var recoveryScore: String {
            tr("readiness.recoveryScore", defaultValue: "Recovery")
        }
        static var sleepHours: String {
            tr("readiness.sleepHours", defaultValue: "Sleep (hours)")
        }
        static var illnessQuestion: String {
            tr("readiness.illnessQuestion", defaultValue: "Feeling unwell or sick?")
        }
        static var startSession: String {
            tr("readiness.startSession", defaultValue: "Continue to Workout")
        }
        static var restRecommended: String {
            tr("readiness.restRecommended", defaultValue: "Rest Recommended Today")
        }
        static var backHome: String {
            tr("readiness.backHome", defaultValue: "Back to Home")
        }
        static var levelHigh: String {
            tr("readiness.level.high", defaultValue: "Ready")
        }
        static var levelModerate: String {
            tr("readiness.level.moderate", defaultValue: "Moderate")
        }
        static var levelLow: String {
            tr("readiness.level.low", defaultValue: "Low")
        }
        static var levelDoNotTrain: String {
            tr("readiness.level.doNotTrain", defaultValue: "Rest Today")
        }
        static var warningRedFlag: String {
            tr("readiness.warning.redFlag", defaultValue: "Medical red flag detected — stop and seek evaluation")
        }
        static var warningIllness: String {
            tr("readiness.warning.illness", defaultValue: "Illness detected — rest until symptom-free")
        }
        static var warningHighPain: String {
            tr("readiness.warning.highPain", defaultValue: "High pain score — stop and seek medical evaluation")
        }
        static var warningModeratePain: String {
            tr("readiness.warning.moderatePain", defaultValue: "Moderate-high pain — suspend push-up training for 7 days")
        }
        static var warningMildPain: String {
            tr("readiness.warning.mildPain", defaultValue: "Mild pain — reduce volume and remove painful variations")
        }
        static var warningVeryHighFatigue: String {
            tr("readiness.warning.veryHighFatigue", defaultValue: "Very high fatigue — consider a deload")
        }
        static var warningElevatedFatigue: String {
            tr("readiness.warning.elevatedFatigue", defaultValue: "Elevated fatigue or low recovery — reduced volume recommended")
        }
        static var warningLowSleep: String {
            tr("readiness.warning.lowSleep", defaultValue: "Low sleep average — recovery may be compromised")
        }
    }

    // MARK: - Feature Extras

    enum Extra {
        static var languageSystem: String {
            tr("settings.language.system", defaultValue: "System Default")
        }
        static var languageEnglish: String {
            tr("settings.language.english", defaultValue: "English")
        }
        static var languageTurkish: String {
            tr("settings.language.turkish", defaultValue: "Türkçe")
        }
        static var languageRestartHint: String {
            tr("settings.language.restartHint", defaultValue: "Language changes apply across screens; some system elements update after restarting the app.")
        }
        static var daysPerWeek: String {
            tr("settings.daysPerWeek", defaultValue: "days/week")
        }
        static var programVersion: String {
            tr("settings.programVersion", defaultValue: "Program Version")
        }
        static var resetSuccess: String {
            tr("settings.resetSuccess", defaultValue: "All data has been reset.")
        }
        static var strictStandard: String {
            tr("test.strictStandard", defaultValue: "Strict Form Standard")
        }
        static var skipRampUp: String {
            tr("test.skipRampUp", defaultValue: "Skip Ramp-Up")
        }
        static var startAttempt: String {
            tr("test.startAttempt", defaultValue: "Start Max Attempt")
        }
        static var proceedAnyway: String {
            tr("test.proceedAnyway", defaultValue: "Test Anyway")
        }
        static var testWarningTitle: String {
            tr("test.warningTitle", defaultValue: "Caution")
        }
        static var levelAdvanced: String {
            tr("test.levelAdvanced", defaultValue: "Level Up!")
        }
        static var levelRegressed: String {
            tr("test.levelRegressed", defaultValue: "Level Adjusted")
        }
        static var confirmationNeeded: String {
            tr("test.confirmationNeeded", defaultValue: "Milestone target reached! One more confirming test will unlock the next level.")
        }
        static var noDataYet: String {
            tr("progress.noDataYet", defaultValue: "Complete workouts and tests to see your charts.")
        }
        static var bestMax: String {
            tr("progress.bestMax", defaultValue: "Best Max")
        }
        static var avgRPE: String {
            tr("progress.avgRPE", defaultValue: "Avg RPE")
        }
        static var scheduledSession: String {
            tr("calendar.scheduledSession", defaultValue: "Scheduled Session")
        }
        static var repsUnit: String {
            tr("workout.repsUnit", defaultValue: "reps")
        }
        static var settingsSaved: String {
            tr("common.saved", defaultValue: "Saved")
        }
        static var naturalTempo: String {
            tr("workout.tempo.natural", defaultValue: "Natural")
        }
        static var cadenceTempo: String {
            tr("workout.tempo.cadence", defaultValue: "Cadence")
        }
        static func holdSecondsText(_ seconds: Int) -> String {
            let template = tr("workout.holdSeconds.template", defaultValue: "%llds hold")
            return String(format: template, seconds)
        }
        static func perSideText(_ count: Int) -> String {
            let template = tr("workout.perSide.template", defaultValue: "%lld / side")
            return String(format: template, count)
        }
        static var testWarningPain: String {
            tr("test.warning.pain", defaultValue: "Recent check-in reported pain. Testing is allowed, but consider resting first.")
        }
        static var testWarningFatigue: String {
            tr("test.warning.fatigue", defaultValue: "High fatigue reported. Results may be below your true max.")
        }
        static func testWarningRest(hours: Int) -> String {
            let template = tr("test.warning.rest.template", defaultValue: "Less than %lldh rest since your last session.")
            return String(format: template, hours)
        }
    }

    // MARK: - Training Phases

    enum Phase {
        static func name(forRawId rawId: String) -> String {
            switch rawId {
            case "P1_FOUNDATION":        return tr("phase.p1.name", defaultValue: "Foundation")
            case "P2_BASE_ENDURANCE":    return tr("phase.p2.name", defaultValue: "Endurance")
            case "P3_STRENGTH_ENDURANCE":return tr("phase.p3.name", defaultValue: "Strength")
            case "P4_FATIGUE_RESISTANCE":return tr("phase.p4.name", defaultValue: "Advanced")
            case "P5_SPECIFICITY":       return tr("phase.p5.name", defaultValue: "Mastery")
            case "P6_PEAK_AND_TAPER":    return tr("phase.p6.name", defaultValue: "Peak")
            default:                     return tr("phase.p1.name", defaultValue: "Foundation")
            }
        }

        static func objective(forRawId rawId: String, fallback: String) -> String {
            switch rawId {
            case "P1_FOUNDATION":
                return tr("phase.p1.objective", defaultValue: "Learn strict push-up mechanics and build the maximal-strength base for reliable floor repetitions.")
            case "P2_BASE_ENDURANCE":
                return tr("phase.p2.objective", defaultValue: "Build general local muscular endurance and motor control at moderate relative intensity with low fatigue.")
            case "P3_STRENGTH_ENDURANCE":
                return tr("phase.p3.objective", defaultValue: "Raise strength reserve (weighted and paused work) while expanding sustainable submaximal volume.")
            case "P4_FATIGUE_RESISTANCE":
                return tr("phase.p4.objective", defaultValue: "Develop fatigue resistance, pacing and volume tolerance with density and long paced sets.")
            case "P5_SPECIFICITY":
                return tr("phase.p5.objective", defaultValue: "Rehearse the single long set: rhythm, breathing, technique under fatigue and psychological tolerance.")
            case "P6_PEAK_AND_TAPER":
                return tr("phase.p6.objective", defaultValue: "Peak and taper for one standardized 200-repetition attempt while preserving strength reserve.")
            default:
                return fallback
            }
        }
    }

    // MARK: - Milestone Celebration

    enum Milestone {
        static var title: String {
            tr("milestone.title", defaultValue: "New Milestone!")
        }
        static var goalAchieved: String {
            tr("milestone.goalAchieved", defaultValue: "🎉 Goal Achieved!")
        }

        static func message(reps: Int, exerciseName: String) -> String {
            let template = tr("milestone.message.template",
                                  defaultValue: "You can now do %lld %@. Keep going!")
            return String(format: template, reps, exerciseName)
        }

        static func goalMessage(exerciseName: String) -> String {
            let template = tr("milestone.goalMessage.template",
                                  defaultValue: "You have reached 200 %@. Welcome to The 200 Club.")
            return String(format: template, exerciseName)
        }
    }

    // MARK: - Notifications

    enum Notification {
        static var reminderTitle: String {
            tr("notification.reminder.title", defaultValue: "Time to Train")
        }
        static var reminderBody: String {
            tr("notification.reminder.body", defaultValue: "Your push-up session is waiting for you.")
        }
        static var testReminderTitle: String {
            tr("notification.testReminder.title", defaultValue: "Test Day")
        }
        static var testReminderBody: String {
            tr("notification.testReminder.body", defaultValue: "It's time to test your max push-ups.")
        }
        static var restDayTitle: String {
            tr("notification.restDay.title", defaultValue: "Rest Day")
        }
        static var restDayBody: String {
            tr("notification.restDay.body", defaultValue: "Recovery is part of the process. Enjoy your rest.")
        }

        static func milestoneTitle(reps: Int) -> String {
            let template = tr("notification.milestone.title.template",
                                  defaultValue: "Milestone: %lld Push-Ups!")
            return String(format: template, reps)
        }
    }

    // MARK: - Errors

    enum Error {
        static var programLoadTitle: String {
            tr("error.programLoad.title", defaultValue: "Unable to Load Program")
        }
        static var programLoadMessage: String {
            tr("error.programLoad.message", defaultValue: "The training program could not be loaded. Please try again.")
        }
        static var generic: String {
            tr("error.generic", defaultValue: "Something went wrong. Please try again.")
        }
    }

    // MARK: - Common

    enum Common {
        static var continueAction: String {
            tr("common.continue", defaultValue: "Continue")
        }
        static var cancel: String {
            tr("common.cancel", defaultValue: "Cancel")
        }
        static var done: String {
            tr("common.done", defaultValue: "Done")
        }
        static var save: String {
            tr("common.save", defaultValue: "Save")
        }
        static var delete: String {
            tr("common.delete", defaultValue: "Delete")
        }
        static var confirm: String {
            tr("common.confirm", defaultValue: "Confirm")
        }
        static var ok: String {
            tr("common.ok", defaultValue: "OK")
        }
        static var retry: String {
            tr("common.retry", defaultValue: "Try Again")
        }
        static var loading: String {
            tr("common.loading", defaultValue: "Loading…")
        }
        static var seeAll: String {
            tr("common.seeAll", defaultValue: "See All")
        }

        static func weeksCount(_ count: Int) -> String {
            let template = tr("common.weeksCount.template", defaultValue: "%lld wk")
            return String(format: template, count)
        }

        static func daysCount(_ count: Int) -> String {
            let template = tr("common.daysCount.template", defaultValue: "%lld d")
            return String(format: template, count)
        }

        static func abbreviatedDate(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.locale = AppLocalization.shared.effectiveLocale
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return formatter.string(from: date)
        }
    }

    // MARK: - Accessibility

    enum Accessibility {
        static func progressPercent(_ percent: Int) -> String {
            let template = tr("a11y.progressPercent.template", defaultValue: "%lld percent")
            return String(format: template, percent)
        }

        static func levelBadge(level: Int) -> String {
            let template = tr("a11y.levelBadge.template", defaultValue: "Level %lld")
            return String(format: template, level)
        }

        static func statCard(title: String, value: String) -> String {
            "\(title): \(value)"
        }

        static func restTimer(seconds: Int) -> String {
            let template = tr("a11y.restTimer.template",
                                  defaultValue: "Rest timer, %lld seconds remaining")
            return String(format: template, seconds)
        }

        static func milestoneReached(reps: Int, exerciseName: String) -> String {
            let template = tr("a11y.milestoneReached.template",
                                  defaultValue: "Milestone reached: %lld %@")
            return String(format: template, reps, exerciseName)
        }

        static func workoutSet(number: Int, exercise: String, reps: Int, state: String) -> String {
            let template = tr("a11y.workoutSet.template",
                                  defaultValue: "Set %lld, %@, %lld reps, %@")
            return String(format: template, number, exercise, reps, state)
        }
    }
}

// swiftlint:enable type_body_length file_length
