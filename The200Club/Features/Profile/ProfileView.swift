// ProfileView.swift
// The200Club
//
// User profile screen:
//   - Level badge, phase name & physiological objective
//   - Editable name & optional measurements (height / weight)
//   - Manual level adjustment with confirmation alert
//   - Navigation link to Settings

import SwiftUI

struct ProfileView: View {

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @State private var viewModel: ProfileViewModel?
    @State private var showLevelAdjustAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                if let vm = viewModel {
                    profileContent(vm)
                } else {
                    SwiftUI.ProgressView()
                }
            }
            .navigationTitle(Strings.Profile.title)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(theme.accent)
                    }
                    .accessibilityLabel(Strings.Settings.title)
                    .accessibilityIdentifier(AccessibilityID.Profile.settingsButton)
                }
            }
            .onAppear {
                if let vm = viewModel {
                    vm.reload()
                } else {
                    viewModel = ProfileViewModel(coordinator: coordinator)
                }
            }
            .onChange(of: coordinator.preferredLanguage) {
                viewModel?.reload()
            }
        }
    }

    @ViewBuilder
    private func profileContent(_ vm: ProfileViewModel) -> some View {
        @Bindable var vm = vm

        ScrollView {
            VStack(spacing: Spacing.xLarge) {
                // Header card
                HStack(spacing: Spacing.medium) {
                    LevelBadge(level: vm.currentLevel, phaseName: vm.phaseName)

                    VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                        Text("\(Strings.Profile.level) \(vm.currentLevel) · \(vm.phaseName)")
                            .font(AppTypography.title3)
                            .foregroundStyle(theme.textPrimary)

                        Text(vm.phaseObjective)
                            .font(AppTypography.caption)
                            .foregroundStyle(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("\(Strings.Profile.memberSince): \(Strings.Common.abbreviatedDate(vm.memberSince))")
                            .font(AppTypography.caption2)
                            .foregroundStyle(theme.textTertiary)
                    }

                    Spacer()
                }
                .padding(Spacing.medium)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))

                // Name & Measurements
                VStack(alignment: .leading, spacing: Spacing.small) {
                    SectionHeader(Strings.Profile.measurements)

                    VStack(spacing: Spacing.small) {
                        labeledField(
                            label: Strings.Profile.name,
                            placeholder: Strings.Profile.namePlaceholder,
                            text: $vm.displayName,
                            keyboard: .default
                        )

                        Divider().overlay(theme.divider)

                        labeledField(
                            label: "\(Strings.Profile.height) (cm)",
                            placeholder: "175",
                            text: $vm.heightCmText,
                            keyboard: .decimalPad
                        )

                        Divider().overlay(theme.divider)

                        labeledField(
                            label: "\(Strings.Profile.weight) (kg)",
                            placeholder: "75",
                            text: $vm.weightKgText,
                            keyboard: .decimalPad
                        )
                    }
                    .padding(Spacing.medium)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))

                    if vm.savedBannerVisible {
                        InfoBanner(.success, Strings.Extra.settingsSaved)
                    }

                    PrimaryButton(Strings.Common.save, icon: "checkmark") {
                        vm.saveProfile()
                    }
                }

                // Manual Level Adjustment
                VStack(alignment: .leading, spacing: Spacing.small) {
                    SectionHeader(Strings.Profile.adjustLevel)

                    VStack(spacing: Spacing.medium) {
                        Stepper(
                            "\(Strings.Profile.level): \(vm.selectedManualLevel)",
                            value: $vm.selectedManualLevel,
                            in: 1...40
                        )
                        .font(AppTypography.bodyBold)
                        .foregroundStyle(theme.textPrimary)

                        SecondaryButton(Strings.Profile.adjustLevel, icon: "slider.horizontal.3") {
                            showLevelAdjustAlert = true
                        }
                        .disabled(vm.selectedManualLevel == vm.currentLevel)
                    }
                    .padding(Spacing.medium)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
                }
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.bottom, Spacing.xxLarge)
        }
        .alert(Strings.Profile.adjustLevel, isPresented: $showLevelAdjustAlert) {
            Button(Strings.Common.confirm, role: .destructive) {
                vm.applyManualLevelAdjustment()
            }
            Button(Strings.Common.cancel, role: .cancel) { }
        } message: {
            Text(Strings.Profile.adjustLevelWarning)
        }
    }

    @ViewBuilder
    private func labeledField(
        label: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType
    ) -> some View {
        HStack {
            Text(label)
                .font(AppTypography.body)
                .foregroundStyle(theme.textPrimary)

            Spacer()

            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .font(AppTypography.body)
                .foregroundStyle(theme.accent)
                .frame(maxWidth: 160)
        }
    }
}
