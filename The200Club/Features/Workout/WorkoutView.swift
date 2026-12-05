// WorkoutView.swift
// The200Club
//
// Active workout screen:
//   - Warm-up checklist before main work
//   - Current set card with target reps, tempo, RIR, and +/- rep adjuster
//   - Rest timer overlay/card between sets
//   - Full block/set list showing completed, current, and upcoming sets
//   - Post-workout summary with RPE slider, notes, and save button

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct WorkoutView: View {

    @State var viewModel: WorkoutViewModel
    let onFinished: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var showCancelAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                switch viewModel.stage {
                case .warmup:
                    warmupView
                case .active:
                    activeWorkoutView
                case .resting:
                    restingView
                case .summary:
                    summaryView
                }
            }
            .navigationTitle(viewModel.plan.sessionName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if viewModel.stage != .summary {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(Strings.Common.cancel) {
                            showCancelAlert = true
                        }
                        .foregroundStyle(theme.danger)
                    }
                }
            }
            .alert(Strings.Workout.cancelWorkout, isPresented: $showCancelAlert) {
                Button(Strings.Workout.cancelWorkout, role: .destructive) {
                    viewModel.stopRestTimer()
                    dismiss()
                }
                Button(Strings.Common.continueAction, role: .cancel) { }
            } message: {
                Text(Strings.Workout.cancelConfirm)
            }
            .onAppear {
                #if canImport(UIKit)
                UIApplication.shared.isIdleTimerDisabled = viewModel.keepScreenOnDuringWorkout
                #endif
            }
            .onDisappear {
                viewModel.stopRestTimer()
                #if canImport(UIKit)
                UIApplication.shared.isIdleTimerDisabled = false
                #endif
            }
        }
    }

    // MARK: - Warm-Up View

    @ViewBuilder
    private var warmupView: some View {
        ScrollView {
            VStack(spacing: Spacing.large) {
                SectionHeader(Strings.Workout.warmUp)

                if !viewModel.warmupItems.isEmpty {
                    VStack(spacing: Spacing.small) {
                        ForEach(viewModel.warmupItems) { item in
                            HStack(spacing: Spacing.small) {
                                Image(systemName: "flame.fill")
                                    .foregroundStyle(theme.accent)

                                VStack(alignment: .leading, spacing: Spacing.xxxSmall) {
                                    Text(item.title)
                                        .font(AppTypography.bodyBold)
                                        .foregroundStyle(theme.textPrimary)

                                    if !item.detail.isEmpty {
                                        Text(item.detail)
                                            .font(AppTypography.caption)
                                            .foregroundStyle(theme.textSecondary)
                                    }
                                }

                                Spacer()
                            }
                            .padding(Spacing.medium)
                            .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
                        }
                    }
                    .padding(.horizontal, Spacing.medium)
                }

                VStack(spacing: Spacing.small) {
                    PrimaryButton(Strings.Workout.beginMainWork, icon: "play.fill") {
                        viewModel.beginMainWork()
                    }
                    .accessibilityIdentifier(AccessibilityID.Workout.beginMainWorkButton)
                    SecondaryButton(Strings.Workout.skipWarmup) {
                        viewModel.beginMainWork()
                    }
                    .accessibilityIdentifier(AccessibilityID.Workout.skipWarmupButton)
                }
                .padding(.horizontal, Spacing.medium)
                .padding(.top, Spacing.medium)
            }
            .padding(.vertical, Spacing.medium)
        }
    }

    // MARK: - Active Workout View

    @ViewBuilder
    private var activeWorkoutView: some View {
        ScrollView {
            VStack(spacing: Spacing.large) {
                // Progress bar
                progressHeader

                // Current Set Card
                if let current = viewModel.currentSet {
                    currentSetCard(current)
                }

                // Set List
                VStack(spacing: 0) {
                    SectionHeader(Strings.Workout.mainWork)

                    VStack(spacing: 0) {
                        ForEach(viewModel.sets) { set in
                            WorkoutSetRow(
                                setNumber: set.setNumberInBlock,
                                targetReps: set.targetReps,
                                exerciseName: set.exerciseName,
                                state: viewModel.state(for: set)
                            )
                            Divider().overlay(theme.divider)
                        }
                    }
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
                    .padding(.horizontal, Spacing.medium)
                }
            }
            .padding(.vertical, Spacing.medium)
        }
    }

    @ViewBuilder
    private var progressHeader: some View {
        VStack(spacing: Spacing.xSmall) {
            HStack {
                Text("\(viewModel.completedCount + viewModel.skippedSetIds.count) / \(viewModel.sets.count)")
                    .font(AppTypography.monoFootnote)
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Text(viewModel.elapsedDurationFormatted)
                    .font(AppTypography.monoFootnote)
                    .foregroundStyle(theme.textSecondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(theme.surfaceSecondary)
                        .frame(height: 6)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(theme.accent)
                        .frame(width: geo.size.width * viewModel.progressFraction, height: 6)
                        .animation(AnimationTokens.spring, value: viewModel.progressFraction)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, Spacing.medium)
    }

    @ViewBuilder
    private func currentSetCard(_ set: ActiveWorkoutSet) -> some View {
        VStack(spacing: Spacing.medium) {
            Text("\(Strings.Workout.set) \(set.setNumberInBlock) / \(set.totalSetsInBlock)")
                .font(AppTypography.caption)
                .foregroundStyle(theme.accent)
                .textCase(.uppercase)

            Text(set.exerciseName)
                .font(AppTypography.title2)
                .foregroundStyle(theme.textPrimary)
                .multilineTextAlignment(.center)

            // Rep or Hold Target + Stepper
            if let hold = set.holdSeconds, set.setScheme == .isometric {
                Text("\(hold)s")
                    .font(AppTypography.displayLarge)
                    .foregroundStyle(theme.textPrimary)
            } else {
                HStack(spacing: Spacing.xLarge) {
                    Button {
                        if viewModel.currentRepsInput > 0 {
                            viewModel.currentRepsInput -= 1
                        }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(theme.textSecondary)
                    }
                    .accessibilityLabel("Decrease reps")

                    VStack(spacing: 2) {
                        Text("\(viewModel.currentRepsInput)")
                            .font(AppTypography.displayLarge)
                            .foregroundStyle(theme.textPrimary)
                            .contentTransition(.numericText())

                        Text(Strings.Workout.actualReps)
                            .font(AppTypography.caption)
                            .foregroundStyle(theme.textSecondary)
                    }

                    Button {
                        viewModel.currentRepsInput += 1
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(theme.accent)
                    }
                    .accessibilityLabel("Increase reps")
                }
            }

            // Metadata pills (RIR, Tempo, Rest)
            HStack(spacing: Spacing.small) {
                metaPill("\(Strings.Workout.targetRIRLabel): \(set.rirTarget)")
                metaPill("\(Strings.Workout.tempoLabel): \(set.tempoText)")
                metaPill(Strings.Workout.restSeconds(set.restSeconds))
            }

            // Actions
            VStack(spacing: Spacing.small) {
                PrimaryButton(Strings.Workout.completeSet, icon: "checkmark") {
                    viewModel.completeCurrentSet()
                }
                .accessibilityIdentifier(AccessibilityID.Workout.completeSetButton)

                SecondaryButton(Strings.Workout.skipSet) {
                    viewModel.skipCurrentSet()
                }
                .accessibilityIdentifier(AccessibilityID.Workout.skipSetButton)
            }
        }
        .padding(Spacing.large)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.xLarge))
        .padding(.horizontal, Spacing.medium)
    }

    @ViewBuilder
    private func metaPill(_ text: String) -> some View {
        Text(text)
            .font(AppTypography.caption2)
            .foregroundStyle(theme.textSecondary)
            .padding(.horizontal, Spacing.xSmall)
            .padding(.vertical, Spacing.xxSmall)
            .background(theme.surfaceSecondary, in: Capsule())
    }

    // MARK: - Resting View

    @ViewBuilder
    private var restingView: some View {
        VStack(spacing: Spacing.xxLarge) {
            Spacer()

            RestTimerView(
                remainingSeconds: viewModel.restRemainingSeconds,
                totalSeconds: viewModel.restTotalSeconds
            )

            if let nextSet = viewModel.currentSet {
                VStack(spacing: Spacing.xxSmall) {
                    Text(nextSet.exerciseName)
                        .font(AppTypography.title3)
                        .foregroundStyle(theme.textPrimary)

                    Text("\(Strings.Workout.set) \(nextSet.setNumberInBlock) · \(Strings.Workout.repsCount(nextSet.targetReps))")
                        .font(AppTypography.subheadline)
                        .foregroundStyle(theme.textSecondary)
                }
            }

            Spacer()

            PrimaryButton(Strings.Workout.skipRest, icon: "forward.fill") {
                viewModel.skipRest()
            }
            .accessibilityIdentifier(AccessibilityID.Workout.skipRestButton)
            .padding(.horizontal, Spacing.xLarge)
            .padding(.bottom, Spacing.xxLarge)
        }
    }

    // MARK: - Summary View

    @ViewBuilder
    private var summaryView: some View {
        @Bindable var vm = viewModel

        ScrollView {
            VStack(spacing: Spacing.xLarge) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(theme.success)
                    .padding(.top, Spacing.large)

                Text(Strings.Workout.summaryTitle)
                    .font(AppTypography.title)
                    .foregroundStyle(theme.textPrimary)

                LazyVGrid(
                    columns: [.init(.flexible()), .init(.flexible())],
                    spacing: Spacing.small
                ) {
                    StatCard(
                        title: Strings.Workout.totalReps,
                        value: "\(viewModel.totalRepsCompleted)",
                        icon: "flame.fill"
                    )
                    StatCard(
                        title: Strings.Workout.setsCompleted,
                        value: "\(viewModel.completedCount)/\(viewModel.sets.count)",
                        icon: "checkmark.circle.fill",
                        tint: theme.success
                    )
                    StatCard(
                        title: Strings.Workout.duration,
                        value: viewModel.elapsedDurationFormatted,
                        icon: "clock.fill"
                    )
                }

                // RPE Slider
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    HStack {
                        Text(Strings.Workout.sessionRPE)
                            .font(AppTypography.bodyBold)
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text(String(format: "%.1f / 10", viewModel.sessionRPE))
                            .font(AppTypography.monoSmall)
                            .foregroundStyle(theme.accent)
                    }
                    Slider(value: $vm.sessionRPE, in: 1...10, step: 0.5)
                        .tint(theme.accent)
                }
                .padding(Spacing.medium)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))

                // Notes
                TextField(Strings.Workout.notesPlaceholder, text: $vm.notes, axis: .vertical)
                    .lineLimit(3...5)
                    .padding(Spacing.medium)
                    .foregroundStyle(theme.textPrimary)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))

                PrimaryButton(Strings.Workout.saveWorkout, icon: "checkmark.circle.fill") {
                    viewModel.saveWorkout()
                    dismiss()
                    onFinished()
                }
                .accessibilityIdentifier(AccessibilityID.Workout.saveWorkoutButton)
                .padding(.top, Spacing.small)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.bottom, Spacing.xxLarge)
        }
    }
}
