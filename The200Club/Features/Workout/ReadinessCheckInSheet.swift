// ReadinessCheckInSheet.swift
// The200Club
//
// Pre-workout readiness check-in sheet.
// Captures pain (0–10 NRS), fatigue (0–10), recovery (0–10),
// sleep hours, and illness status, then evaluates readiness via
// ReadinessEvaluator.
//
// Safety gates (R01–R05) cannot be overridden when shouldSkipSession == true.

import SwiftUI

struct ReadinessCheckInSheet: View {

    let onProceed: (ReadinessResult) -> Void
    let onSkipForRest: () -> Void

    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var painScore: Double = 0
    @State private var fatigueScore: Double = 3
    @State private var recoveryScore: Double = 7
    @State private var sleepHours: Double = 7.5
    @State private var illnessFlag: Bool = false

    private var evaluation: ReadinessResult {
        let recentWorkouts = coordinator.workoutRepository.fetchRecent(1)
        let daysSinceLast: Int
        if let last = recentWorkouts.first {
            daysSinceLast = Calendar.current.dateComponents([.day], from: last.completedAt, to: Date()).day ?? 1
        } else {
            daysSinceLast = 1
        }

        let avgSleep = coordinator.checkInRepository.averageSleepLast7Days()
        let effectiveSleepAvg = (avgSleep + sleepHours) / 2.0

        let input = ReadinessInput(
            painScore: Int(painScore),
            painNextDayScore: 0,
            fatigueScore: Int(fatigueScore),
            recoveryScore: Int(recoveryScore),
            sleepHoursLast7DayAvg: effectiveSleepAvg,
            daysSinceLastSession: daysSinceLast,
            illnessFlag: illnessFlag,
            redFlags: []
        )
        return ReadinessEvaluator.evaluate(input)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: Spacing.large) {
                        statusBanner

                        sliderCard(
                            title: Strings.Readiness.painLevel,
                            value: $painScore,
                            range: 0...10,
                            step: 1,
                            valueText: "\(Int(painScore))/10"
                        )

                        sliderCard(
                            title: Strings.Readiness.fatigueLevel,
                            value: $fatigueScore,
                            range: 0...10,
                            step: 1,
                            valueText: "\(Int(fatigueScore))/10"
                        )

                        sliderCard(
                            title: Strings.Readiness.recoveryScore,
                            value: $recoveryScore,
                            range: 0...10,
                            step: 1,
                            valueText: "\(Int(recoveryScore))/10"
                        )

                        sliderCard(
                            title: Strings.Readiness.sleepHours,
                            value: $sleepHours,
                            range: 3...12,
                            step: 0.5,
                            valueText: String(format: "%.1f h", sleepHours)
                        )

                        illnessCard

                        actionButtons
                    }
                    .padding(Spacing.medium)
                }
            }
            .navigationTitle(Strings.Readiness.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Strings.Common.cancel) {
                        dismiss()
                    }
                    .foregroundStyle(theme.accent)
                }
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var statusBanner: some View {
        let result = evaluation
        let severity: BannerSeverity = {
            if result.shouldSkipSession { return .danger }
            if !result.warningCodes.isEmpty { return .warning }
            return .success
        }()

        let message: String = {
            if let firstCode = result.warningCodes.first {
                return localizedWarning(for: firstCode)
            }
            return localizedLevelLabel(for: result.level)
        }()

        InfoBanner(severity, message)
    }

    private func localizedLevelLabel(for level: ReadinessLevel) -> String {
        switch level {
        case .high:       return Strings.Readiness.levelHigh
        case .moderate:   return Strings.Readiness.levelModerate
        case .low:        return Strings.Readiness.levelLow
        case .doNotTrain: return Strings.Readiness.levelDoNotTrain
        }
    }

    private func localizedWarning(for code: ReadinessWarningCode) -> String {
        switch code {
        case .redFlagDetected:              return Strings.Readiness.warningRedFlag
        case .illnessDetected:              return Strings.Readiness.warningIllness
        case .highPainScore:                return Strings.Readiness.warningHighPain
        case .moderateHighPain:             return Strings.Readiness.warningModeratePain
        case .mildPain:                     return Strings.Readiness.warningMildPain
        case .veryHighFatigue:              return Strings.Readiness.warningVeryHighFatigue
        case .elevatedFatigueOrLowRecovery: return Strings.Readiness.warningElevatedFatigue
        case .lowSleepAverage:              return Strings.Readiness.warningLowSleep
        }
    }

    @ViewBuilder
    private func sliderCard(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        valueText: String
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack {
                Text(title)
                    .font(AppTypography.bodyBold)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text(valueText)
                    .font(AppTypography.monoSmall)
                    .foregroundStyle(theme.accent)
            }

            Slider(value: value, in: range, step: step)
                .tint(theme.accent)
        }
        .padding(Spacing.medium)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
    }

    @ViewBuilder
    private var illnessCard: some View {
        Toggle(isOn: $illnessFlag) {
            Text(Strings.Readiness.illnessQuestion)
                .font(AppTypography.body)
                .foregroundStyle(theme.textPrimary)
        }
        .tint(theme.danger)
        .padding(Spacing.medium)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
    }

    @ViewBuilder
    private var actionButtons: some View {
        let result = evaluation

        VStack(spacing: Spacing.small) {
            if result.shouldSkipSession {
                InfoBanner(.danger, Strings.Readiness.restRecommended)

                PrimaryButton(Strings.Readiness.backHome, icon: "bed.double.fill") {
                    saveCheckIn(result: result)
                    dismiss()
                    onSkipForRest()
                }
                .accessibilityIdentifier(AccessibilityID.Readiness.restButton)
            } else {
                PrimaryButton(Strings.Readiness.startSession, icon: "play.fill") {
                    saveCheckIn(result: result)
                    dismiss()
                    onProceed(result)
                }
                .accessibilityIdentifier(AccessibilityID.Readiness.continueButton)
            }
        }
        .padding(.top, Spacing.small)
    }

    // MARK: - Persistence

    private func saveCheckIn(result: ReadinessResult) {
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        let log = CheckInLog(
            painScore: Int(painScore),
            fatigueScore: Int(fatigueScore),
            recoveryScore: Int(recoveryScore),
            sleepHours: sleepHours,
            illnessFlag: illnessFlag,
            readinessLevel: result.level.label,
            recommendedVolumeMultiplier: result.volumeMultiplier,
            levelAtTime: profile.currentLevel
        )
        coordinator.checkInRepository.save(log)
    }
}
