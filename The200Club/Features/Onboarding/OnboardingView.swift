// OnboardingView.swift
// The200Club
//
// The onboarding flow shown on first launch.
//
// Screens (in order):
//   1. Welcome — app intro with tagline
//   2. Ability — baseline push-up max entry
//   3. Schedule — preferred training days
//   4. Reminder — notification time (optional)
//
// Language and appearance selection are deferred to Settings
// to keep onboarding short and focused.
//
// On completion, creates the UserProfile and marks onboarding done.

import SwiftUI
import SwiftData

struct OnboardingView: View {

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    @State private var currentPage = 0
    @State private var maxPushups: String = ""
    @State private var selectedDays: Set<Int> = [1, 3, 5]  // Mon, Wed, Fri
    @State private var reminderEnabled = false
    @State private var reminderTime = Calendar.current.date(
        from: DateComponents(hour: 9, minute: 0)
    ) ?? Date()

    private let totalPages = 4

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Page indicator
                HStack(spacing: Spacing.xSmall) {
                    ForEach(0..<totalPages, id: \.self) { index in
                        Capsule()
                            .fill(index == currentPage ? theme.accent : theme.surfaceSecondary)
                            .frame(width: index == currentPage ? 24 : 8, height: 4)
                            .animation(AnimationTokens.fast, value: currentPage)
                    }
                }
                .padding(.top, Spacing.medium)
                .padding(.bottom, Spacing.large)

                // Page content
                TabView(selection: $currentPage) {
                    WelcomePage()
                        .tag(0)

                    AbilityPage(maxPushups: $maxPushups)
                        .tag(1)

                    SchedulePage(selectedDays: $selectedDays)
                        .tag(2)

                    ReminderPage(
                        reminderEnabled: $reminderEnabled,
                        reminderTime: $reminderTime
                    )
                    .tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(AnimationTokens.standard, value: currentPage)

                // Bottom buttons
                bottomButtons
                    .padding(.horizontal, Spacing.xLarge)
                    .padding(.bottom, Spacing.xxLarge)
            }
        }
    }

    // MARK: - Bottom Buttons

    @ViewBuilder
    private var bottomButtons: some View {
        VStack(spacing: Spacing.small) {
            if currentPage < totalPages - 1 {
                PrimaryButton(Strings.Onboarding.next) {
                    withAnimation { currentPage += 1 }
                }
                .disabled(currentPage == 1 && parsedMax == nil)
                .accessibilityIdentifier(AccessibilityID.Onboarding.nextButton)

                if currentPage > 0 {
                    SecondaryButton(Strings.Onboarding.back) {
                        withAnimation { currentPage -= 1 }
                    }
                    .accessibilityIdentifier(AccessibilityID.Onboarding.backButton)
                }
            } else {
                PrimaryButton(Strings.Onboarding.getStarted, icon: "arrow.right") {
                    completeOnboarding()
                }
                .accessibilityIdentifier(AccessibilityID.Onboarding.getStartedButton)
            }
        }
    }

    // MARK: - Parsed Max

    private var parsedMax: Int? {
        let value = Int(maxPushups)
        guard let v = value, v >= 0, v <= 500 else { return nil }
        return v
    }

    // MARK: - Completion

    private func completeOnboarding() {
        let initialMax = parsedMax ?? 0

        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )

        profile.updateMax(initialMax)
        profile.preferredTrainingDays = Array(selectedDays).sorted()
        profile.notificationsEnabled = reminderEnabled

        if reminderEnabled {
            let components = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
            profile.reminderTimeMinutes = (components.hour ?? 9) * 60 + (components.minute ?? 0)
        }

        profile.cycleStartDate = Date()

        let settings = coordinator.settingsRepository.getOrCreateSettings()
        settings.dailyReminderEnabled = reminderEnabled
        settings.updatedAt = Date()

        coordinator.profileRepository.completeOnboarding(for: profile)
        coordinator.completeOnboarding()

        if reminderEnabled {
            Task {
                await coordinator.notificationService.requestPermissionIfNeeded(settings: settings)
                await coordinator.syncNotifications()
            }
        }
    }
}

// MARK: - Page 1: Welcome

private struct WelcomePage: View {

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: Spacing.xLarge) {
            Spacer()

            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 72))
                .foregroundStyle(theme.accent)

            VStack(spacing: Spacing.small) {
                Text(Strings.Onboarding.welcomeTitle)
                    .font(AppTypography.title)
                    .foregroundStyle(theme.textPrimary)
                    .multilineTextAlignment(.center)

                Text(Strings.Onboarding.welcomeSubtitle)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Spacing.xLarge)

            Spacer()
            Spacer()
        }
    }
}

// MARK: - Page 2: Ability

private struct AbilityPage: View {

    @Binding var maxPushups: String
    @Environment(\.theme) private var theme
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: Spacing.xLarge) {
            Spacer()

            Image(systemName: "bolt.fill")
                .font(.system(size: 48))
                .foregroundStyle(theme.accent)

            VStack(spacing: Spacing.small) {
                Text(Strings.Onboarding.currentLevelTitle)
                    .font(AppTypography.title2)
                    .foregroundStyle(theme.textPrimary)
                    .multilineTextAlignment(.center)

                Text(Strings.Onboarding.currentLevelSubtitle)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Spacing.xLarge)

            TextField(Strings.Onboarding.enterYourMax, text: $maxPushups)
                .keyboardType(.numberPad)
                .font(AppTypography.displayMedium)
                .multilineTextAlignment(.center)
                .foregroundStyle(theme.textPrimary)
                .focused($isFocused)
                .accessibilityIdentifier(AccessibilityID.Onboarding.maxInputField)
                .padding(.horizontal, Spacing.huge)
                .onAppear { isFocused = true }

            // Level preview
            if let max = Int(maxPushups), max >= 0 {
                let level = LevelCalculator.level(forCurrentMax: max)
                let milestone = LevelCalculator.targetMilestone(forLevel: level)

                VStack(spacing: Spacing.xxSmall) {
                    Text("\(Strings.Home.level) \(level)")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(theme.accent)

                    Text("\(Strings.Home.nextMilestone): \(milestone)")
                        .font(AppTypography.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                .transition(.opacity)
            }

            Spacer()
            Spacer()
        }
    }
}

// MARK: - Page 3: Schedule

private struct SchedulePage: View {

    @Binding var selectedDays: Set<Int>
    @Environment(\.theme) private var theme

    private var dayNames: [(number: Int, short: String)] {
        let formatter = DateFormatter()
        formatter.locale = AppLocalization.shared.effectiveLocale
        // Monday=1 through Sunday=7 (ISO)
        // Calendar shortWeekdaySymbols starts with Sunday (index 0)
        let symbols = formatter.shortWeekdaySymbols ?? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        return [
            (1, symbols[1]), // Mon
            (2, symbols[2]), // Tue
            (3, symbols[3]), // Wed
            (4, symbols[4]), // Thu
            (5, symbols[5]), // Fri
            (6, symbols[6]), // Sat
            (7, symbols[0]), // Sun
        ]
    }

    var body: some View {
        VStack(spacing: Spacing.xLarge) {
            Spacer()

            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 48))
                .foregroundStyle(theme.accent)

            VStack(spacing: Spacing.small) {
                Text(Strings.Onboarding.scheduleTitle)
                    .font(AppTypography.title2)
                    .foregroundStyle(theme.textPrimary)

                Text(Strings.Onboarding.scheduleSubtitle)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Spacing.xLarge)

            // Day selector
            HStack(spacing: Spacing.xSmall) {
                ForEach(dayNames, id: \.number) { day in
                    let isSelected = selectedDays.contains(day.number)

                    Button {
                        if isSelected {
                            // Don't allow deselecting if only 2 days remain
                            if selectedDays.count > 2 {
                                selectedDays.remove(day.number)
                            }
                        } else {
                            selectedDays.insert(day.number)
                        }
                    } label: {
                        Text(day.short)
                            .font(AppTypography.caption)
                            .fontWeight(isSelected ? .bold : .regular)
                            .frame(width: 42, height: 42)
                            .foregroundStyle(isSelected ? .white : theme.textSecondary)
                            .background(
                                isSelected ? theme.accent : theme.surfaceSecondary,
                                in: Circle()
                            )
                    }
                    .accessibilityLabel(day.short)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }

            Text("\(selectedDays.count) \(Strings.Extra.daysPerWeek)")
                .font(AppTypography.footnote)
                .foregroundStyle(theme.textTertiary)

            Spacer()
            Spacer()
        }
    }
}

// MARK: - Page 4: Reminder

private struct ReminderPage: View {

    @Binding var reminderEnabled: Bool
    @Binding var reminderTime: Date
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: Spacing.xLarge) {
            Spacer()

            Image(systemName: "bell.badge.fill")
                .font(.system(size: 48))
                .foregroundStyle(theme.accent)

            VStack(spacing: Spacing.small) {
                Text(Strings.Onboarding.reminderTitle)
                    .font(AppTypography.title2)
                    .foregroundStyle(theme.textPrimary)

                Text(Strings.Onboarding.reminderSubtitle)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Spacing.xLarge)

            Toggle(isOn: $reminderEnabled) {
                Text(Strings.Settings.dailyReminder)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textPrimary)
            }
            .tint(theme.accent)
            .padding(.horizontal, Spacing.xxLarge)

            if reminderEnabled {
                DatePicker(
                    Strings.Settings.reminderTime,
                    selection: $reminderTime,
                    displayedComponents: .hourAndMinute
                )
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(height: 120)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer()
        }
        .animation(AnimationTokens.standard, value: reminderEnabled)
    }
}
