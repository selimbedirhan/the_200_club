// ProgressScreenView.swift
// The200Club
//
// Progress & Statistics screen:
//   - Overview cards (Total Reps, Total Workouts, Best Max, Longest Streak)
//   - Swift Charts: Max Over Time line chart + Weekly Volume bar chart
//   - Milestones Grid (5 to 200 push-ups)
//   - Test History and Level Timeline

import SwiftUI
import Charts

struct ProgressScreenView: View {

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @State private var viewModel: ProgressViewModel?

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                if let vm = viewModel {
                    ScrollView {
                        VStack(spacing: Spacing.xLarge) {
                            overviewGrid(vm)
                            maxOverTimeChart(vm)
                            weeklyVolumeChart(vm)
                            milestonesSection(vm)
                            testHistorySection(vm)
                            levelTimelineSection(vm)
                        }
                        .padding(.horizontal, Spacing.medium)
                        .padding(.bottom, Spacing.xxLarge)
                    }
                } else {
                    SwiftUI.ProgressView()
                }
            }
            .navigationTitle(Strings.Progress.title)
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if let vm = viewModel {
                    vm.reload()
                } else {
                    viewModel = ProgressViewModel(coordinator: coordinator)
                }
            }
        }
    }

    // MARK: - Overview Grid

    @ViewBuilder
    private func overviewGrid(_ vm: ProgressViewModel) -> some View {
        let stats = vm.stats

        VStack(spacing: Spacing.small) {
            SectionHeader(Strings.Progress.overview)

            LazyVGrid(
                columns: [.init(.flexible()), .init(.flexible())],
                spacing: Spacing.small
            ) {
                StatCard(
                    title: Strings.Progress.totalReps,
                    value: "\(stats?.totalReps ?? 0)",
                    icon: "flame.fill"
                )
                StatCard(
                    title: Strings.Progress.totalWorkouts,
                    value: "\(stats?.totalWorkouts ?? 0)",
                    icon: "checkmark.circle.fill",
                    tint: theme.success
                )
                StatCard(
                    title: Strings.Extra.bestMax,
                    value: "\(vm.bestMax)",
                    icon: "trophy.fill",
                    tint: Color(hex: 0xFFD700)
                )
                StatCard(
                    title: Strings.Progress.longestStreak,
                    value: Strings.Common.weeksCount(stats?.longestStreakWeeks ?? 0),
                    icon: "calendar.badge.checkmark"
                )
            }
        }
    }

    // MARK: - Max Over Time Chart

    @ViewBuilder
    private func maxOverTimeChart(_ vm: ProgressViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            SectionHeader(Strings.Progress.maxOverTime)

            if vm.maxChartData.isEmpty {
                emptyChartCard
            } else {
                Chart(vm.maxChartData) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Reps", point.value)
                    )
                    .foregroundStyle(theme.accent.opacity(0.18))

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Reps", point.value)
                    )
                    .foregroundStyle(theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Reps", point.value)
                    )
                    .foregroundStyle(theme.accent)
                }
                .frame(height: 180)
                .padding(Spacing.medium)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
            }
        }
    }

    // MARK: - Weekly Volume Chart

    @ViewBuilder
    private func weeklyVolumeChart(_ vm: ProgressViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            SectionHeader(Strings.Progress.weeklyVolume)

            if vm.weeklyVolumeData.allSatisfy({ $0.totalReps == 0 }) {
                emptyChartCard
            } else {
                Chart(vm.weeklyVolumeData) { item in
                    BarMark(
                        x: .value("Week", item.weekLabel),
                        y: .value("Reps", item.totalReps)
                    )
                    .foregroundStyle(theme.accent.gradient)
                    .cornerRadius(4)
                }
                .frame(height: 180)
                .padding(Spacing.medium)
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
            }
        }
    }

    @ViewBuilder
    private var emptyChartCard: some View {
        Text(Strings.Extra.noDataYet)
            .font(AppTypography.subheadline)
            .foregroundStyle(theme.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(Spacing.large)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
    }

    // MARK: - Milestones Grid

    @ViewBuilder
    private func milestonesSection(_ vm: ProgressViewModel) -> some View {
        let milestoneColumns = Array(repeating: GridItem(.flexible(), spacing: Spacing.xSmall), count: 5)

        VStack(alignment: .leading, spacing: Spacing.small) {
            SectionHeader(Strings.Progress.milestones)

            LazyVGrid(columns: milestoneColumns, spacing: Spacing.xSmall) {
                ForEach(vm.allMilestones, id: \.self) { milestone in
                    let isAchieved = vm.achievedMilestones.contains(milestone)

                    Text("\(milestone)")
                        .font(AppTypography.monoFootnote)
                        .fontWeight(isAchieved ? .bold : .regular)
                        .foregroundStyle(isAchieved ? .white : theme.textTertiary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            isAchieved
                                ? (milestone == 200 ? Color(hex: 0xFFD700) : theme.success)
                                : theme.surfaceSecondary,
                            in: RoundedRectangle(cornerRadius: CornerRadius.small)
                        )
                }
            }
            .padding(Spacing.medium)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
        }
    }

    // MARK: - Test History

    @ViewBuilder
    private func testHistorySection(_ vm: ProgressViewModel) -> some View {
        if !vm.testHistory.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.small) {
                SectionHeader(Strings.Progress.testHistory)

                VStack(spacing: 0) {
                    ForEach(vm.testHistory.prefix(10), id: \.testId) { test in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Strings.Workout.repsCount(test.score))
                                    .font(AppTypography.bodyBold)
                                    .foregroundStyle(theme.textPrimary)

                                Text(Strings.Common.abbreviatedDate(test.testedAt))
                                    .font(AppTypography.caption)
                                    .foregroundStyle(theme.textSecondary)
                            }
                            Spacer()
                            Text("\(Strings.Home.level) \(test.levelAtTime)")
                                .font(AppTypography.caption)
                                .foregroundStyle(theme.accent)
                        }
                        .padding(Spacing.medium)

                        Divider().overlay(theme.divider)
                    }
                }
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
            }
        }
    }

    // MARK: - Level Timeline

    @ViewBuilder
    private func levelTimelineSection(_ vm: ProgressViewModel) -> some View {
        if !vm.levelHistory.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.small) {
                SectionHeader(Strings.Progress.levelTimeline)

                VStack(spacing: 0) {
                    ForEach(vm.levelHistory.prefix(10), id: \.changeId) { change in
                        HStack {
                            Image(systemName: change.isPositive ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                                .foregroundStyle(change.isPositive ? theme.success : theme.warning)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(Strings.Home.level) \(change.fromLevel) → \(change.toLevel)")
                                    .font(AppTypography.bodyBold)
                                    .foregroundStyle(theme.textPrimary)

                                Text(Strings.Common.abbreviatedDate(change.changedAt))
                                    .font(AppTypography.caption)
                                    .foregroundStyle(theme.textSecondary)
                            }

                            Spacer()

                            if let rule = change.triggeredByRule {
                                Text(rule)
                                    .font(AppTypography.monoFootnote)
                                    .foregroundStyle(theme.textTertiary)
                            }
                        }
                        .padding(Spacing.medium)

                        Divider().overlay(theme.divider)
                    }
                }
                .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
            }
        }
    }
}
