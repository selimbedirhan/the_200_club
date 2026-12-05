// RestTimerView.swift
// The200Club
//
// A countdown timer displayed between sets during a workout.
// Shows remaining seconds in a large monospaced font with a
// circular progress ring draining as time passes.
//
// This is a pure display component — the timer logic lives in the
// workout view model. This view receives the remaining seconds and
// total duration as inputs.
//
// Usage:
//   RestTimerView(remainingSeconds: 45, totalSeconds: 60)

import SwiftUI

/// A visual countdown timer for rest periods between sets.
struct RestTimerView: View {

    /// Seconds remaining in the rest period.
    let remainingSeconds: Int

    /// Total duration of this rest period (for progress calculation).
    let totalSeconds: Int

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: Spacing.medium) {
            // "Rest" label
            Text(Strings.Workout.rest)
                .font(AppTypography.subheadline)
                .foregroundStyle(theme.textSecondary)

            // Timer ring
            ProgressRing(
                progress: progress,
                lineWidth: 6,
                tint: timerColor
            ) {
                Text(timeString)
                    .font(AppTypography.monoMedium)
                    .foregroundStyle(theme.textPrimary)
                    .contentTransition(.numericText(countsDown: true))
            }
            .frame(width: 120, height: 120)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Strings.Accessibility.restTimer(seconds: remainingSeconds))
        .accessibilityValue("\(remainingSeconds)")
    }

    // MARK: - Computed Properties

    private var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return Double(remainingSeconds) / Double(totalSeconds)
    }

    private var timeString: String {
        if remainingSeconds >= 60 {
            let minutes = remainingSeconds / 60
            let seconds = remainingSeconds % 60
            return String(format: "%d:%02d", minutes, seconds)
        } else {
            return "\(remainingSeconds)"
        }
    }

    /// Color shifts from accent → warning → danger as time runs out.
    private var timerColor: Color {
        if remainingSeconds <= 5 {
            return theme.danger
        } else if remainingSeconds <= 10 {
            return theme.warning
        } else {
            return theme.accent
        }
    }
}

// MARK: - Preview

#Preview("Rest Timer") {
    VStack(spacing: Spacing.xxLarge) {
        RestTimerView(remainingSeconds: 45, totalSeconds: 60)
        RestTimerView(remainingSeconds: 8, totalSeconds: 60)
        RestTimerView(remainingSeconds: 3, totalSeconds: 60)
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
