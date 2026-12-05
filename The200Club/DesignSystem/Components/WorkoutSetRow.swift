// WorkoutSetRow.swift
// The200Club
//
// A row displaying a single set within a workout session.
// Shows set number, target reps, exercise name, and completion state.
// Used in the workout flow screen to list all sets in the current block.
//
// Usage:
//   WorkoutSetRow(
//       setNumber: 3,
//       targetReps: 12,
//       exerciseName: "Standard Push-Up",
//       state: .current
//   )

import SwiftUI

/// The completion state of a workout set.
enum SetState: Equatable {
    /// Not yet attempted.
    case upcoming
    /// Currently active (the user should perform this set next).
    case current
    /// Completed successfully with the actual reps performed.
    case completed(actualReps: Int)
    /// Skipped (user chose to skip).
    case skipped
}

/// A row representing one set in a workout.
struct WorkoutSetRow: View {

    let setNumber: Int
    let targetReps: Int
    let exerciseName: String
    let state: SetState

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: Spacing.small) {
            // Set number indicator
            ZStack {
                Circle()
                    .fill(indicatorBackground)
                    .frame(width: 36, height: 36)

                Group {
                    switch state {
                    case .completed:
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    case .skipped:
                        Image(systemName: "forward.fill")
                            .font(.caption2)
                            .foregroundStyle(theme.textTertiary)
                    default:
                        Text("\(setNumber)")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(setNumberColor)
                    }
                }
            }

            // Exercise and rep info
            VStack(alignment: .leading, spacing: Spacing.xxxSmall) {
                Text(exerciseName)
                    .font(state == .current ? AppTypography.bodyBold : AppTypography.body)
                    .foregroundStyle(textColor)

                Text(repLabel)
                    .font(AppTypography.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Spacer()

            // Rep count / status
            Text(statusText)
                .font(AppTypography.monoSmall)
                .foregroundStyle(statusColor)
        }
        .padding(.vertical, Spacing.xSmall)
        .padding(.horizontal, Spacing.medium)
        .background(state == .current ? theme.accentSoft : .clear)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    // MARK: - Computed Properties

    private var indicatorBackground: Color {
        switch state {
        case .completed: return theme.success
        case .current:   return theme.accent
        case .upcoming:  return theme.surfaceSecondary
        case .skipped:   return theme.surfaceSecondary
        }
    }

    private var setNumberColor: Color {
        switch state {
        case .current:  return .white
        case .upcoming: return theme.textSecondary
        default:        return theme.textTertiary
        }
    }

    private var textColor: Color {
        switch state {
        case .completed: return theme.textSecondary
        case .skipped:   return theme.textTertiary
        case .current:   return theme.textPrimary
        case .upcoming:  return theme.textPrimary
        }
    }

    private var repLabel: String {
        "\(targetReps) reps"
    }

    private var statusText: String {
        switch state {
        case .upcoming:                   return "\(targetReps)"
        case .current:                    return "\(targetReps)"
        case .completed(let actualReps):  return "\(actualReps)"
        case .skipped:                    return "—"
        }
    }

    private var statusColor: Color {
        switch state {
        case .completed(let actual) where actual >= targetReps:
            return theme.success
        case .completed:
            return theme.warning
        case .current:
            return theme.accent
        case .upcoming:
            return theme.textSecondary
        case .skipped:
            return theme.textTertiary
        }
    }

    private var accessibilityText: String {
        switch state {
        case .upcoming:
            return "Set \(setNumber), \(exerciseName), \(targetReps) reps, upcoming"
        case .current:
            return "Set \(setNumber), \(exerciseName), \(targetReps) reps, current set"
        case .completed(let actual):
            return "Set \(setNumber), \(exerciseName), completed \(actual) of \(targetReps) reps"
        case .skipped:
            return "Set \(setNumber), \(exerciseName), skipped"
        }
    }
}

// MARK: - Preview

#Preview("Workout Set Rows") {
    VStack(spacing: 0) {
        WorkoutSetRow(setNumber: 1, targetReps: 15, exerciseName: "Standard Push-Up", state: .completed(actualReps: 15))
        Divider()
        WorkoutSetRow(setNumber: 2, targetReps: 12, exerciseName: "Standard Push-Up", state: .completed(actualReps: 10))
        Divider()
        WorkoutSetRow(setNumber: 3, targetReps: 12, exerciseName: "Standard Push-Up", state: .current)
        Divider()
        WorkoutSetRow(setNumber: 4, targetReps: 10, exerciseName: "Wide Push-Up", state: .upcoming)
        Divider()
        WorkoutSetRow(setNumber: 5, targetReps: 8, exerciseName: "Diamond Push-Up", state: .upcoming)
    }
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
