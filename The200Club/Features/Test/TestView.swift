// TestView.swift
// The200Club
//
// Interactive flow for Manual ("Test My Max"), Scheduled, and Final 200 tests.
// Includes instructions, ramp-up sets checklist, max rep entry, result summary,
// and milestone celebration overlay.

import SwiftUI

struct TestView: View {

    @State var viewModel: TestViewModel
    let onFinished: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isRepsFocused: Bool
    @State private var showMilestoneOverlay = false

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                switch viewModel.stage {
                case .instructions:
                    instructionsView
                case .rampUp:
                    rampUpView
                case .attempt:
                    attemptView
                case .result:
                    resultView
                }

                if showMilestoneOverlay, let milestone = viewModel.reachedMilestone {
                    MilestoneView(milestone: milestone, exerciseName: "Push-Ups") {
                        showMilestoneOverlay = false
                    }
                    .transition(.opacity)
                }
            }
            .navigationTitle(viewModel.isFinal200Attempt ? Strings.Test.final200Title : Strings.Test.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if viewModel.stage != .result {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(Strings.Common.cancel) {
                            dismiss()
                        }
                        .foregroundStyle(theme.accent)
                    }
                }
            }
        }
    }

    // MARK: - Stage 1: Instructions

    @ViewBuilder
    private var instructionsView: some View {
        ScrollView {
            VStack(spacing: Spacing.large) {
                Image(systemName: viewModel.isFinal200Attempt ? "crown.fill" : "bolt.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(theme.accent)
                    .padding(.top, Spacing.medium)

                VStack(spacing: Spacing.xSmall) {
                    Text(viewModel.isManual ? Strings.Test.manualTitle : Strings.Test.scheduledTitle)
                        .font(AppTypography.title2)
                        .foregroundStyle(theme.textPrimary)

                    Text(viewModel.isManual ? Strings.Test.manualSubtitle : Strings.Test.scheduledSubtitle)
                        .font(AppTypography.body)
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                if let warning = viewModel.eligibilityWarning {
                    InfoBanner(.warning, warning)
                }

                // Form Standard Card
                VStack(alignment: .leading, spacing: Spacing.small) {
                    Text(Strings.Extra.strictStandard)
                        .font(AppTypography.bodyBold)
                        .foregroundStyle(theme.textPrimary)

                    Text(Strings.Test.instructionsText)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.medium)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))

                VStack(spacing: Spacing.small) {
                    PrimaryButton(Strings.Common.continueAction, icon: "arrow.right") {
                        viewModel.startRampUp()
                    }
                    .accessibilityIdentifier(AccessibilityID.Test.continueButton)
                }
                .padding(.top, Spacing.small)
            }
            .padding(.horizontal, Spacing.medium)
        }
    }

    // MARK: - Stage 2: Ramp-Up

    @ViewBuilder
    private var rampUpView: some View {
        ScrollView {
            VStack(spacing: Spacing.large) {
                SectionHeader(Strings.Test.rampUpSets)

                VStack(spacing: Spacing.small) {
                    ForEach(viewModel.rampSets) { item in
                        let isDone = viewModel.completedRampSetIds.contains(item.id)

                        Button {
                            viewModel.toggleRampSet(item.id)
                        } label: {
                            HStack(spacing: Spacing.small) {
                                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(isDone ? theme.success : theme.textTertiary)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(Strings.Workout.set) \(item.setNumber)")
                                        .font(AppTypography.bodyBold)
                                        .foregroundStyle(theme.textPrimary)

                                    Text("\(Strings.Workout.repsCount(item.targetReps)) · \(Strings.Workout.restSeconds(item.restSeconds))")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(theme.textSecondary)
                                }

                                Spacer()
                            }
                            .padding(Spacing.medium)
                            .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
                        }
                    }
                }
                .padding(.horizontal, Spacing.medium)

                InfoBanner(.info, Strings.Workout.restSeconds(viewModel.restBeforeTestSeconds))
                    .padding(.horizontal, Spacing.medium)

                VStack(spacing: Spacing.small) {
                    PrimaryButton(Strings.Extra.startAttempt, icon: "bolt.fill") {
                        viewModel.proceedToAttempt()
                    }
                    .accessibilityIdentifier(AccessibilityID.Test.startAttemptButton)
                    SecondaryButton(Strings.Extra.skipRampUp) {
                        viewModel.proceedToAttempt()
                    }
                    .accessibilityIdentifier(AccessibilityID.Test.skipRampUpButton)
                }
                .padding(.horizontal, Spacing.medium)
            }
            .padding(.vertical, Spacing.medium)
        }
    }

    // MARK: - Stage 3: Attempt & Score Entry

    @ViewBuilder
    private var attemptView: some View {
        @Bindable var vm = viewModel

        ScrollView {
            VStack(spacing: Spacing.large) {
                VStack(spacing: Spacing.xSmall) {
                    Text(Strings.Test.maxAttempt)
                        .font(AppTypography.title2)
                        .foregroundStyle(theme.textPrimary)

                    Text(Strings.Test.enterResult)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(.top, Spacing.medium)

                TextField("0", text: $vm.repsInputText)
                    .keyboardType(.numberPad)
                    .font(AppTypography.displayLarge)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.textPrimary)
                    .focused($isRepsFocused)
                    .accessibilityIdentifier(AccessibilityID.Test.repsInputField)
                    .padding(Spacing.large)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.xLarge))
                    .onAppear { isRepsFocused = true }

                // Post-test pain & RPE
                VStack(alignment: .leading, spacing: Spacing.small) {
                    HStack {
                        Text(Strings.Workout.sessionRPE)
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text(String(format: "%.1f / 10", viewModel.testRPE))
                            .font(AppTypography.monoSmall)
                            .foregroundStyle(theme.accent)
                    }
                    Slider(value: $vm.testRPE, in: 1...10, step: 0.5)
                        .tint(theme.accent)

                    Divider().overlay(theme.divider)

                    HStack {
                        Text(Strings.Readiness.painLevel)
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text("\(Int(viewModel.painAfter)) / 10")
                            .font(AppTypography.monoSmall)
                            .foregroundStyle(viewModel.painAfter >= 5 ? theme.danger : theme.accent)
                    }
                    Slider(value: $vm.painAfter, in: 0...10, step: 1)
                        .tint(viewModel.painAfter >= 5 ? theme.danger : theme.accent)
                }
                .padding(Spacing.medium)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))

                PrimaryButton(Strings.Test.submitResult, icon: "checkmark.circle.fill") {
                    isRepsFocused = false
                    viewModel.submitResult()
                    if viewModel.reachedMilestone != nil {
                        withAnimation(AnimationTokens.standard) {
                            showMilestoneOverlay = true
                        }
                    }
                }
                .disabled(viewModel.parsedReps == nil)
                .accessibilityIdentifier(AccessibilityID.Test.submitButton)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.bottom, Spacing.xxLarge)
        }
    }

    // MARK: - Stage 4: Result

    @ViewBuilder
    private var resultView: some View {
        ScrollView {
            VStack(spacing: Spacing.xLarge) {
                Image(systemName: viewModel.isNewPersonalBest ? "trophy.fill" : "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(viewModel.isNewPersonalBest ? Color(hex: 0xFFD700) : theme.success)
                    .padding(.top, Spacing.large)

                VStack(spacing: Spacing.xxSmall) {
                    Text(viewModel.isNewPersonalBest ? Strings.Test.newMax : Strings.Test.resultTitle)
                        .font(AppTypography.title2)
                        .foregroundStyle(theme.textPrimary)

                    Text("\(viewModel.recordedScore)")
                        .font(AppTypography.displayLarge)
                        .foregroundStyle(theme.accent)
                }

                LazyVGrid(
                    columns: [.init(.flexible()), .init(.flexible())],
                    spacing: Spacing.small
                ) {
                    StatCard(
                        title: Strings.Test.previousMax,
                        value: "\(viewModel.previousMax)",
                        icon: "clock.arrow.circlepath"
                    )
                    StatCard(
                        title: Strings.Home.level,
                        value: "\(viewModel.newLevel)",
                        icon: "chart.bar.fill",
                        tint: viewModel.newLevel > viewModel.previousLevel ? theme.success : nil
                    )
                }

                if viewModel.newLevel > viewModel.previousLevel {
                    InfoBanner(.success, "\(Strings.Extra.levelAdvanced) \(Strings.Home.level) \(viewModel.previousLevel) → \(viewModel.newLevel)")
                } else if viewModel.newLevel < viewModel.previousLevel {
                    InfoBanner(.warning, "\(Strings.Extra.levelRegressed): \(Strings.Home.level) \(viewModel.previousLevel) → \(viewModel.newLevel)")
                } else if viewModel.needsConfirmationTest {
                    InfoBanner(.info, Strings.Extra.confirmationNeeded)
                }

                if let note = viewModel.adaptiveOutput?.note {
                    InfoBanner(.info, note)
                }

                PrimaryButton(Strings.Common.done) {
                    dismiss()
                    onFinished()
                }
                .accessibilityIdentifier(AccessibilityID.Test.doneButton)
                .padding(.top, Spacing.small)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.bottom, Spacing.xxLarge)
        }
    }
}
