// CalendarView.swift
// The200Club
//
// Monthly calendar screen showing workout, test, rest, and missed days,
// with a detail card below for the selected date.

import SwiftUI

struct CalendarView: View {

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @State private var viewModel: CalendarViewModel?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.xxSmall), count: 7)

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                if let vm = viewModel {
                    ScrollView {
                        VStack(spacing: Spacing.large) {
                            monthHeader(vm)
                            calendarGrid(vm)
                            legendRow
                            dayDetailsCard(vm)
                        }
                        .padding(.horizontal, Spacing.medium)
                        .padding(.bottom, Spacing.xxLarge)
                    }
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Strings.Calendar.title)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if let vm = viewModel {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(Strings.Calendar.today) {
                            vm.jumpToToday()
                        }
                        .foregroundStyle(theme.accent)
                        .accessibilityIdentifier(AccessibilityID.Calendar.todayButton)
                    }
                }
            }
            .onAppear {
                if let vm = viewModel {
                    vm.reload()
                } else {
                    viewModel = CalendarViewModel(coordinator: coordinator)
                }
            }
            .onChange(of: coordinator.preferredLanguage) {
                viewModel?.reload()
            }
        }
    }

    // MARK: - Month Header

    @ViewBuilder
    private func monthHeader(_ vm: CalendarViewModel) -> some View {
        HStack {
            Button {
                vm.previousMonth()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.accent)
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel("Previous month")
            .accessibilityIdentifier(AccessibilityID.Calendar.previousMonthButton)

            Spacer()

            Text(vm.monthTitle)
                .font(AppTypography.title3)
                .foregroundStyle(theme.textPrimary)

            Spacer()

            Button {
                vm.nextMonth()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.accent)
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel("Next month")
            .accessibilityIdentifier(AccessibilityID.Calendar.nextMonthButton)
        }
        .padding(.top, Spacing.xSmall)
    }

    // MARK: - Calendar Grid

    @ViewBuilder
    private func calendarGrid(_ vm: CalendarViewModel) -> some View {
        VStack(spacing: Spacing.small) {
            // Weekday headers
            LazyVGrid(columns: columns, spacing: Spacing.xxSmall) {
                ForEach(Array(vm.weekdayHeaders.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(AppTypography.caption2)
                        .foregroundStyle(theme.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Day cells
            LazyVGrid(columns: columns, spacing: Spacing.xSmall) {
                ForEach(vm.days) { item in
                    dayCell(item, vm: vm)
                }
            }
        }
        .padding(Spacing.medium)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
    }

    @ViewBuilder
    private func dayCell(_ item: CalendarDayItem, vm: CalendarViewModel) -> some View {
        let isSelected = Calendar.current.isDate(item.date, inSameDayAs: vm.selectedDate)

        Button {
            vm.selectDate(item.date)
        } label: {
            VStack(spacing: 3) {
                Text("\(item.dayNumber)")
                    .font(item.isToday ? AppTypography.subheadlineBold : AppTypography.subheadline)
                    .foregroundStyle(dayTextColor(item, isSelected: isSelected))

                Circle()
                    .fill(dotColor(for: item.status))
                    .frame(width: 6, height: 6)
                    .opacity(item.isInCurrentMonth ? 1 : 0.3)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.small)
                    .fill(isSelected ? theme.accentSoft : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.small)
                    .strokeBorder(item.isToday ? theme.accent : .clear, lineWidth: 1.5)
            )
        }
        .opacity(item.isInCurrentMonth ? 1.0 : 0.4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(Strings.Common.abbreviatedDate(item.date)), \(dayStatusText(item.status))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func dayTextColor(_ item: CalendarDayItem, isSelected: Bool) -> Color {
        if isSelected || item.isToday {
            return theme.accent
        }
        return item.isInCurrentMonth ? theme.textPrimary : theme.textTertiary
    }

    private func dotColor(for status: CalendarDayStatus) -> Color {
        switch status {
        case .workoutCompleted: return theme.success
        case .testCompleted:    return Color(hex: 0xFFD700)
        case .missed:           return theme.warning
        case .scheduled:        return theme.accent.opacity(0.6)
        case .rest, .empty:     return .clear
        }
    }

    // MARK: - Legend

    @ViewBuilder
    private var legendRow: some View {
        HStack(spacing: Spacing.medium) {
            legendItem(color: theme.success, label: Strings.Calendar.workout)
            legendItem(color: Color(hex: 0xFFD700), label: Strings.Calendar.test)
            legendItem(color: theme.accent.opacity(0.6), label: Strings.Extra.scheduledSession)
            legendItem(color: theme.warning, label: Strings.Calendar.missed)
        }
        .font(AppTypography.caption2)
        .foregroundStyle(theme.textSecondary)
    }

    @ViewBuilder
    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: Spacing.xxSmall) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .lineLimit(1)
        }
    }

    // MARK: - Selected Day Details

    @ViewBuilder
    private func dayDetailsCard(_ vm: CalendarViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            SectionHeader(Strings.Calendar.dayDetails)

            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(vm.selectedDateFormatted)
                    .font(AppTypography.bodyBold)
                    .foregroundStyle(theme.textPrimary)

                if let day = vm.selectedDayItem {
                    if day.workouts.isEmpty && day.tests.isEmpty {
                        Text(dayStatusText(day.status))
                            .font(AppTypography.subheadline)
                            .foregroundStyle(theme.textSecondary)
                    } else {
                        ForEach(day.workouts, id: \.workoutId) { workout in
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(theme.success)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(workout.sessionName)
                                        .font(AppTypography.subheadlineBold)
                                        .foregroundStyle(theme.textPrimary)
                                    Text("\(Strings.Workout.repsCount(workout.totalReps)) · \(workout.durationSeconds / 60)m")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(theme.textSecondary)
                                }
                                Spacer()
                            }
                        }

                        ForEach(day.tests, id: \.testId) { test in
                            HStack {
                                Image(systemName: "bolt.circle.fill")
                                    .foregroundStyle(Color(hex: 0xFFD700))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(Strings.Test.title)
                                        .font(AppTypography.subheadlineBold)
                                        .foregroundStyle(theme.textPrimary)
                                    Text(Strings.Workout.repsCount(test.score))
                                        .font(AppTypography.caption)
                                        .foregroundStyle(theme.textSecondary)
                                }
                                Spacer()
                            }
                        }
                    }
                } else {
                    Text(Strings.Calendar.noActivity)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.medium)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
        }
    }

    private func dayStatusText(_ status: CalendarDayStatus) -> String {
        switch status {
        case .scheduled:        return Strings.Extra.scheduledSession
        case .rest:             return Strings.Calendar.rest
        case .missed:           return Strings.Calendar.missed
        case .workoutCompleted: return Strings.Calendar.workout
        case .testCompleted:    return Strings.Calendar.test
        case .empty:            return Strings.Calendar.noActivity
        }
    }
}
