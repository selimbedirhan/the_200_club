// ProgressRing.swift
// The200Club
//
// A circular progress indicator used to show:
//   - Level progress toward the next milestone
//   - Workout completion (sets done / total)
//   - Weekly training completion
//
// The ring animates smoothly when the progress value changes
// and respects the "Reduce Motion" accessibility setting.
//
// Usage:
//   ProgressRing(progress: 0.65, lineWidth: 8) {
//       Text("65%")
//   }

import SwiftUI

/// A circular progress ring with an optional center label.
struct ProgressRing<Label: View>: View {

    /// Progress value from 0.0 to 1.0.
    let progress: Double

    /// The width of the ring stroke.
    let lineWidth: CGFloat

    /// Optional tint color. Defaults to theme accent.
    let tint: Color?

    /// Content displayed in the center of the ring.
    let label: () -> Label

    /// Creates a progress ring.
    ///
    /// - Parameters:
    ///   - progress: A value from 0.0 (empty) to 1.0 (full).
    ///   - lineWidth: Stroke width of the ring. Default is 10.
    ///   - tint: Ring color. Defaults to theme accent.
    ///   - label: A view displayed at the center of the ring.
    init(
        progress: Double,
        lineWidth: CGFloat = 10,
        tint: Color? = nil,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.progress = progress
        self.lineWidth = lineWidth
        self.tint = tint
        self.label = label
    }

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Background track
            Circle()
                .strokeBorder(
                    theme.surfaceSecondary,
                    lineWidth: lineWidth
                )

            // Progress arc
            Circle()
                .trim(from: 0, to: clampedProgress)
                .stroke(
                    tint ?? theme.accent,
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))
                .animation(
                    reduceMotion ? .none : AnimationTokens.spring,
                    value: clampedProgress
                )

            // Center label
            label()
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(clampedProgress * 100)) percent")
    }

    private var clampedProgress: Double {
        min(max(progress, 0), 1)
    }
}

// Convenience initializer when no label is needed.
extension ProgressRing where Label == EmptyView {

    init(
        progress: Double,
        lineWidth: CGFloat = 10,
        tint: Color? = nil
    ) {
        self.init(progress: progress, lineWidth: lineWidth, tint: tint) {
            EmptyView()
        }
    }
}

// MARK: - Preview

#Preview("Progress Ring") {
    HStack(spacing: Spacing.xLarge) {
        ProgressRing(progress: 0.25, lineWidth: 8) {
            Text("25%")
                .font(AppTypography.monoSmall)
                .foregroundStyle(Color(hex: 0xCCD0CF))
        }
        .frame(width: 80, height: 80)

        ProgressRing(progress: 0.65) {
            VStack(spacing: 2) {
                Text("13")
                    .font(AppTypography.displaySmall)
                    .foregroundStyle(Color(hex: 0xCCD0CF))
                Text("of 65")
                    .font(AppTypography.caption)
                    .foregroundStyle(Color(hex: 0x9BA8AB))
            }
        }
        .frame(width: 120, height: 120)

        ProgressRing(progress: 1.0, lineWidth: 6, tint: .green)
            .frame(width: 60, height: 60)
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
