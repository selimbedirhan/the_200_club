// HomeView.swift
// The200Club
//
// The main home screen shown when the user opens the app.
//
// Displays:
//   - Greeting with time-of-day awareness
//   - Level badge + current stats (level, max, streak, workouts)
//   - Today's session summary (or rest day message)
//   - Start Workout / Test My Max buttons
//   - This week's training progress
//
// The view model handles all data fetching and formatting.
// This view only reads and renders.

import SwiftUI

struct HomeView: View {

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @State private var viewModel: HomeViewModel?
    @State private var showReadinessSheet = false
    @State private var activeWorkoutVM: WorkoutViewModel?
    @State private var activeTestVM: TestViewModel?

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                if let vm = viewModel {
                    ScrollView {
                        VStack(spacing: Spacing.xLarge) {
                            headerSection(vm)
                            statsGrid(vm)
                            todaySection(vm)
                            weekSection(vm)
                        }
                        .padding(.horizontal, Spacing.medium)
                        .padding(.bottom, Spacing.xxLarge)
                    }
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Strings.Home.title)
            .navigationBarTitleDisplayMode(.large)
            .onAppear { loadData() }
            .onChange(of: coordinator.preferredLanguage) {
                viewModel?.reload()
            }
            .sheet(isPresented: $showReadinessSheet) {
                ReadinessCheckInSheet(
                    onProceed: { readiness in
                        activeWorkoutVM = WorkoutViewModel(
                            coordinator: coordinator,
                            readiness: readiness
                        )
                    },
                    onSkipForRest: {
                        viewModel?.reload()
                    }
                )
            }
            .fullScreenCover(item: $activeWorkoutVM) { vm in
                WorkoutView(viewModel: vm) {
                    viewModel?.reload()
                }
            }
            .fullScreenCover(item: $activeTestVM) { vm in
                TestView(viewModel: vm) {
                    viewModel?.reload()
                }
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private func headerSection(_ vm: HomeViewModel) -> some View {
        HStack(spacing: Spacing.medium) {
            LevelBadge(level: vm.currentLevel, phaseName: vm.phaseName)

            VStack(alignment: .leading, spacing: Spacing.xxxSmall) {
                Text(vm.greeting)
                    .font(AppTypography.title3)
                    .foregroundStyle(theme.textPrimary)

                Text(vm.motivationalLine)
                    .font(AppTypography.subheadline)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(.top, Spacing.small)
    }

    @ViewBuilder
    private func statsGrid(_ vm: HomeViewModel) -> some View {
        LazyVGrid(
            columns: [.init(.flexible()), .init(.flexible())],
            spacing: Spacing.small
        ) {
            StatCard(
                title: Strings.Home.currentMax,
                value: "\(vm.currentMax)",
                icon: "arrow.up.right"
            )
            StatCard(
                title: Strings.Home.streak,
                value: vm.streakText,
                icon: "flame.fill",
                tint: vm.streakWeeks > 0 ? .orange : nil
            )
            StatCard(
                title: Strings.Home.nextMilestone,
                value: "\(vm.targetMilestone)",
                icon: "flag.fill",
                tint: theme.success
            )
            StatCard(
                title: Strings.Home.totalWorkouts,
                value: "\(vm.totalWorkouts)",
                icon: "checkmark.circle.fill",
                tint: theme.success
            )
        }
    }

    @ViewBuilder
    private func todaySection(_ vm: HomeViewModel) -> some View {
        VStack(spacing: Spacing.small) {
            SectionHeader(Strings.Home.todaysSession)

            if let warning = vm.statusWarning {
                InfoBanner(.warning, warning)
            } else if vm.isTestDue {
                InfoBanner(.info, Strings.Test.scheduledSubtitle)
            }

            if vm.isRestDay {
                restDayCard
            } else {
                todaySessionCard(vm)
            }

            // Action buttons (Start Workout is always available, including rest days)
            VStack(spacing: Spacing.small) {
                PrimaryButton(
                    Strings.Home.startWorkout,
                    icon: "figure.strengthtraining.traditional"
                ) {
                    showReadinessSheet = true
                }
                .accessibilityIdentifier(AccessibilityID.Home.startWorkoutButton)

                if vm.isFinal200Eligible {
                    PrimaryButton(
                        Strings.Test.final200Title,
                        icon: "crown.fill"
                    ) {
                        activeTestVM = TestViewModel(
                            coordinator: coordinator,
                            isManual: true,
                            isFinal200Attempt: true
                        )
                    }
                    .accessibilityIdentifier(AccessibilityID.Home.final200Button)
                }

                SecondaryButton(
                    Strings.Home.testMyMax,
                    icon: "bolt.fill"
                ) {
                    activeTestVM = TestViewModel(
                        coordinator: coordinator,
                        isManual: !vm.isTestDue,
                        isFinal200Attempt: false
                    )
                }
                .accessibilityIdentifier(AccessibilityID.Home.testMyMaxButton)
            }
        }
    }

    @ViewBuilder
    private var restDayCard: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "leaf.fill")
                .font(.title2)
                .foregroundStyle(theme.success)

            VStack(alignment: .leading, spacing: Spacing.xxxSmall) {
                Text(Strings.Home.restDay)
                    .font(AppTypography.bodyBold)
                    .foregroundStyle(theme.textPrimary)

                Text(Strings.Home.restDayMessage)
                    .font(AppTypography.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Spacer()
        }
        .padding(Spacing.medium)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
    }

    @ViewBuilder
    private func todaySessionCard(_ vm: HomeViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            if let sessionName = vm.todaySessionName {
                Text(sessionName)
                    .font(AppTypography.bodyBold)
                    .foregroundStyle(theme.textPrimary)
            }

            if let summary = vm.todaySessionSummary {
                Text(summary)
                    .font(AppTypography.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            // Level progress bar
            VStack(alignment: .leading, spacing: Spacing.xxxSmall) {
                HStack {
                    Text(Strings.Home.level)
                        .font(AppTypography.caption)
                        .foregroundStyle(theme.textSecondary)

                    Spacer()

                    Text("\(vm.currentMax) / \(vm.targetMilestone)")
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
                            .frame(
                                width: geo.size.width * vm.levelProgress,
                                height: 6
                            )
                            .animation(AnimationTokens.spring, value: vm.levelProgress)
                    }
                }
                .frame(height: 6)
            }
        }
        .padding(Spacing.medium)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
    }

    @ViewBuilder
    private func weekSection(_ vm: HomeViewModel) -> some View {
        VStack(spacing: Spacing.small) {
            SectionHeader(Strings.Home.thisWeek)

            HStack(spacing: Spacing.xxSmall) {
                ForEach(vm.weekDays) { day in
                    VStack(spacing: Spacing.xxxSmall) {
                        Text(day.shortName)
                            .font(AppTypography.caption2)
                            .foregroundStyle(theme.textTertiary)

                        ZStack {
                            Circle()
                                .fill(day.backgroundColor(theme: theme))
                                .frame(width: 36, height: 36)

                            if day.isCompleted {
                                Image(systemName: "checkmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                            } else if day.isToday {
                                Circle()
                                    .strokeBorder(theme.accent, lineWidth: 2)
                                    .frame(width: 36, height: 36)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(Spacing.small)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
        }
    }

    // MARK: - Data Loading

    private func loadData() {
        if let vm = viewModel {
            vm.reload()
        } else {
            viewModel = HomeViewModel(coordinator: coordinator)
        }
    }
}
