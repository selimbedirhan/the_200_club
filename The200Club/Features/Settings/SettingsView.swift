// SettingsView.swift
// The200Club
//
// Application settings screen:
//   - Appearance (System / Light / Dark)
//   - Language (System / English / Türkçe)
//   - Notifications & Reminder Time
//   - Workout Behavior (Haptics, Keep Screen On, Rest Timer)
//   - Training Schedule Days
//   - About & Reset All Data

import SwiftUI

struct SettingsView: View {

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @State private var viewModel: SettingsViewModel?
    @State private var showResetAlert = false

    private var dayNames: [(number: Int, short: String)] {
        let formatter = DateFormatter()
        formatter.locale = AppLocalization.shared.effectiveLocale
        let symbols = formatter.shortWeekdaySymbols ?? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        return [
            (1, symbols[1]),
            (2, symbols[2]),
            (3, symbols[3]),
            (4, symbols[4]),
            (5, symbols[5]),
            (6, symbols[6]),
            (7, symbols[0]),
        ]
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            if let vm = viewModel {
                settingsForm(vm)
            } else {
                SwiftUI.ProgressView()
            }
        }
        .navigationTitle(Strings.Settings.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if viewModel == nil {
                viewModel = SettingsViewModel(coordinator: coordinator)
            }
        }
    }

    @ViewBuilder
    private func settingsForm(_ vm: SettingsViewModel) -> some View {
        @Bindable var vm = vm

        Form {
            // Appearance
            Section(Strings.Settings.appearance) {
                Picker(Strings.Settings.appearance, selection: $vm.appearanceMode) {
                    Text(Strings.Settings.appearanceSystem).tag("system")
                    Text(Strings.Settings.appearanceLight).tag("light")
                    Text(Strings.Settings.appearanceDark).tag("dark")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier(AccessibilityID.Settings.appearancePicker)
            }
            .listRowBackground(theme.surface)

            // Language
            Section {
                Picker(Strings.Settings.language, selection: $vm.languageSelection) {
                    Text(Strings.Extra.languageSystem).tag("system")
                    Text(Strings.Extra.languageEnglish).tag("en")
                    Text(Strings.Extra.languageTurkish).tag("tr")
                }
            } header: {
                Text(Strings.Settings.language)
            } footer: {
                Text(Strings.Extra.languageRestartHint)
            }
            .listRowBackground(theme.surface)

            // Training Schedule
            Section(Strings.Settings.trainingSchedule) {
                HStack(spacing: Spacing.xxSmall) {
                    ForEach(dayNames, id: \.number) { day in
                        let isSelected = vm.selectedTrainingDays.contains(day.number)

                        Button {
                            if isSelected {
                                if vm.selectedTrainingDays.count > 2 {
                                    vm.selectedTrainingDays.remove(day.number)
                                }
                            } else {
                                vm.selectedTrainingDays.insert(day.number)
                            }
                        } label: {
                            Text(day.short)
                                .font(AppTypography.caption2)
                                .fontWeight(isSelected ? .bold : .regular)
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .foregroundStyle(isSelected ? .white : theme.textSecondary)
                                .background(
                                    isSelected ? theme.accent : theme.surfaceSecondary,
                                    in: RoundedRectangle(cornerRadius: CornerRadius.small)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, Spacing.xxSmall)
            }
            .listRowBackground(theme.surface)

            // Notifications
            Section(Strings.Settings.notifications) {
                Toggle(Strings.Settings.dailyReminder, isOn: $vm.dailyReminderEnabled)
                    .tint(theme.accent)

                if vm.dailyReminderEnabled {
                    DatePicker(
                        Strings.Settings.reminderTime,
                        selection: $vm.reminderTime,
                        displayedComponents: .hourAndMinute
                    )
                }

                Toggle(Strings.Settings.milestoneNotifications, isOn: $vm.milestoneNotificationsEnabled)
                    .tint(theme.accent)

                Toggle(Strings.Settings.restDayReminders, isOn: $vm.restDayRemindersEnabled)
                    .tint(theme.accent)
            }
            .listRowBackground(theme.surface)

            // Workout Preferences
            Section(Strings.Settings.workout) {
                Toggle(Strings.Settings.haptics, isOn: $vm.hapticsEnabled)
                    .tint(theme.accent)

                Toggle(Strings.Settings.keepScreenOn, isOn: $vm.keepScreenOnDuringWorkout)
                    .tint(theme.accent)

                Toggle(Strings.Settings.showRestTimer, isOn: $vm.showRestTimer)
                    .tint(theme.accent)

                if vm.showRestTimer {
                    Toggle(Strings.Settings.autoStartTimer, isOn: $vm.autoStartRestTimer)
                        .tint(theme.accent)
                }
            }
            .listRowBackground(theme.surface)

            // About
            Section(Strings.Settings.about) {
                LabeledContent(Strings.Settings.version, value: vm.appVersion)
                LabeledContent(Strings.Extra.programVersion, value: vm.programVersion)
            }
            .listRowBackground(theme.surface)

            // Danger Zone
            Section(Strings.Settings.data) {
                Button(role: .destructive) {
                    showResetAlert = true
                } label: {
                    Text(Strings.Settings.resetData)
                }
                .accessibilityIdentifier(AccessibilityID.Settings.resetDataButton)
            }
            .listRowBackground(theme.surface)
        }
        .scrollContentBackground(.hidden)
        .alert(Strings.Settings.resetData, isPresented: $showResetAlert) {
            Button(Strings.Settings.resetDataConfirm, role: .destructive) {
                vm.resetAllData()
            }
            Button(Strings.Common.cancel, role: .cancel) { }
        } message: {
            Text(Strings.Settings.resetDataWarning)
        }
    }
}
