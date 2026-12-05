// AppCoordinator.swift
// The200Club
//
// Central coordinator managing app-level navigation state.
//
// Responsibilities:
//   - Determines whether to show onboarding or the main tab view.
//   - Manages the selected tab.
//   - Provides the resolved theme based on user settings and system appearance.
//
// This is an @Observable class injected into the environment at the app root.
// Views read from it reactively; only coordinating code writes to it.

import SwiftUI
import SwiftData

@MainActor
@Observable
final class AppCoordinator {

    // MARK: - Navigation State

    /// Whether the onboarding flow is currently showing.
    var showOnboarding: Bool

    /// The currently selected tab in the main tab view.
    var selectedTab: AppTab = .home

    /// Observable appearance preference ("system", "light", "dark").
    var appearanceMode: String = "system"

    /// Observable theme identifier.
    var themeId: String = "pushup"

    /// Observable language code override (nil = follow system).
    var preferredLanguage: String? = nil

    // MARK: - Dependencies

    /// The loaded program definition.
    let program: ProgramDefinition

    /// The model context for SwiftData operations.
    let modelContext: ModelContext

    // MARK: - Repositories

    let profileRepository: UserProfileRepository
    let settingsRepository: SettingsRepository
    let workoutRepository: WorkoutRepository
    let testResultRepository: TestResultRepository
    let checkInRepository: CheckInRepository
    let levelChangeRepository: LevelChangeRepository

    // MARK: - Services

    let notificationService: NotificationService
    let workoutScheduler: WorkoutSchedulingService

    // MARK: - Init

    init(program: ProgramDefinition, modelContext: ModelContext) {
        self.program = program
        self.modelContext = modelContext

        let profileRepo = UserProfileRepository(modelContext: modelContext)
        let settingsRepo = SettingsRepository(modelContext: modelContext)
        let workoutRepo = WorkoutRepository(modelContext: modelContext)
        let testResultRepo = TestResultRepository(modelContext: modelContext)
        let checkInRepo = CheckInRepository(modelContext: modelContext)
        let levelChangeRepo = LevelChangeRepository(modelContext: modelContext)

        self.profileRepository = profileRepo
        self.settingsRepository = settingsRepo
        self.workoutRepository = workoutRepo
        self.testResultRepository = testResultRepo
        self.checkInRepository = checkInRepo
        self.levelChangeRepository = levelChangeRepo

        self.notificationService = NotificationService()
        self.workoutScheduler = WorkoutSchedulingService(
            program: program,
            profileRepository: profileRepo,
            workoutRepository: workoutRepo,
            testResultRepository: testResultRepo
        )

        // Check if onboarding has been completed
        let descriptor = FetchDescriptor<UserProfile>()
        let profiles = (try? modelContext.fetch(descriptor)) ?? []
        self.showOnboarding = !(profiles.first?.onboardingCompleted ?? false)

        // Sync initial settings for reactive theme & locale binding
        let settings = settingsRepo.getOrCreateSettings()
        self.appearanceMode = settings.appearanceMode
        self.themeId = settings.themeId
        self.preferredLanguage = settings.preferredLanguage
        AppLocalization.shared.preferredLanguage = settings.preferredLanguage
    }

    // MARK: - Actions

    /// Syncs reactive coordinator state from AppSettings.
    func syncFromSettings(_ settings: AppSettings) {
        appearanceMode = settings.appearanceMode
        themeId = settings.themeId
        preferredLanguage = settings.preferredLanguage
        AppLocalization.shared.preferredLanguage = settings.preferredLanguage
    }

    /// Called when onboarding completes. Transitions to the main app.
    func completeOnboarding() {
        showOnboarding = false
    }

    /// Synchronizes local notifications with the current profile, settings,
    /// workout completion state, and next scheduled test date.
    func syncNotifications() async {
        let profile = profileRepository.getOrCreateProfile(programVersion: program.version)
        let settings = settingsRepository.getOrCreateSettings()
        let summary = workoutScheduler.todaySummary(for: profile)

        await notificationService.syncSchedule(
            profile: profile,
            settings: settings,
            completedWorkoutToday: summary.completedWorkoutToday,
            nextTestDate: summary.nextScheduledTestDate
        )
    }

    /// Resolves the current theme based on settings and system color scheme.
    func resolvedTheme(for colorScheme: ColorScheme) -> any AppColorTheme {
        switch appearanceMode {
        case "light":
            return ThemeRegistry.lightTheme(for: themeId)
        case "dark":
            return ThemeRegistry.darkTheme(for: themeId)
        default: // "system"
            return colorScheme == .dark
                ? ThemeRegistry.darkTheme(for: themeId)
                : ThemeRegistry.lightTheme(for: themeId)
        }
    }

    /// Resolves the preferred ColorScheme override, or nil for system.
    func preferredColorScheme() -> ColorScheme? {
        switch appearanceMode {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    /// Resolves the active Locale for in-app language switching.
    var resolvedLocale: Locale {
        AppLocalization.shared.effectiveLocale
    }
}

// MARK: - Tab Enum

/// The four main tabs of the app.
enum AppTab: String, CaseIterable, Identifiable {
    case home
    case calendar
    case progress
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:     return Strings.Tab.home
        case .calendar: return Strings.Tab.calendar
        case .progress: return Strings.Tab.progress
        case .profile:  return Strings.Tab.profile
        }
    }

    var icon: String {
        switch self {
        case .home:     return "house.fill"
        case .calendar: return "calendar"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .profile:  return "person.fill"
        }
    }
}
