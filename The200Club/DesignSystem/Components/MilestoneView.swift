// MilestoneView.swift
// The200Club
//
// A celebratory view shown when the user reaches a new milestone
// (every 5 reps: 5, 10, 15, … 195, 200). Used as a modal overlay
// or inline card depending on context.
//
// Design:
//   - Large milestone number with the display font
//   - "New Milestone!" heading
//   - Brief congratulatory message
//   - Subtle scale-in animation
//   - Optional confetti overlay (added in the Polish step)
//
// Usage:
//   MilestoneView(milestone: 65, exerciseName: "Push-Ups") {
//       dismiss()
//   }

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// A celebratory view for reaching a new milestone.
struct MilestoneView: View {

    /// The milestone value (e.g., 5, 10, 65, 200).
    let milestone: Int

    /// The exercise name for the message (e.g., "Push-Ups").
    let exerciseName: String

    /// Action to dismiss the celebration.
    let onDismiss: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            ConfettiView()

            VStack(spacing: Spacing.xLarge) {
                Spacer()

                // Trophy icon
                Image(systemName: milestone == 200 ? "crown.fill" : "trophy.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(trophyColor)
                    .scaleEffect(appeared ? 1.0 : 0.3)
                    .opacity(appeared ? 1.0 : 0)

                // Milestone number
                Text("\(milestone)")
                    .font(AppTypography.displayLarge)
                    .foregroundStyle(theme.textPrimary)
                    .scaleEffect(appeared ? 1.0 : 0.5)
                    .opacity(appeared ? 1.0 : 0)

                // Title
                Text(headingText)
                    .font(AppTypography.title2)
                    .foregroundStyle(theme.textPrimary)
                    .opacity(appeared ? 1.0 : 0)

                // Message
                Text(messageText)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.xLarge)
                    .opacity(appeared ? 1.0 : 0)

                Spacer()

                // Dismiss button
                PrimaryButton(Strings.Common.continueAction, icon: "arrow.right") {
                    onDismiss()
                }
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.xxLarge)
                .opacity(appeared ? 1.0 : 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(reduceMotion ? .none : AnimationTokens.celebration) {
                appeared = true
            }
            #if canImport(UIKit)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            #endif
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Strings.Accessibility.milestoneReached(reps: milestone, exerciseName: exerciseName))
        .accessibilityAddTraits(.isModal)
    }

    // MARK: - Computed Properties

    private var headingText: String {
        if milestone == 200 {
            return Strings.Milestone.goalAchieved
        } else {
            return Strings.Milestone.title
        }
    }

    private var messageText: String {
        if milestone == 200 {
            return Strings.Milestone.goalMessage(exerciseName: exerciseName)
        } else {
            return Strings.Milestone.message(reps: milestone, exerciseName: exerciseName)
        }
    }

    private var trophyColor: Color {
        switch milestone {
        case 200:       return Color(hex: 0xFFD700)  // Gold
        case 150...199: return Color(hex: 0xFFD700)  // Gold
        case 100...149: return Color(hex: 0xC0C0C0)  // Silver
        case 50...99:   return Color(hex: 0xCD7F32)  // Bronze
        default:        return theme.accent
        }
    }
}

// MARK: - Preview

#Preview("Milestone — 65") {
    MilestoneView(milestone: 65, exerciseName: "Push-Ups") { }
        .appTheme(PushUpTheme())
}

#Preview("Milestone — 200") {
    MilestoneView(milestone: 200, exerciseName: "Push-Ups") { }
        .appTheme(PushUpTheme())
}
