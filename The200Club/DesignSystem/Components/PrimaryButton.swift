// PrimaryButton.swift
// The200Club
//
// The main call-to-action button used throughout the app.
// Full-width, prominent, with the accent color background.
//
// Usage:
//   PrimaryButton("Start Workout") { startWorkout() }
//   PrimaryButton("Test My Max", icon: "bolt.fill") { beginTest() }

import SwiftUI

/// A prominent, full-width action button.
struct PrimaryButton: View {

    let title: String
    let icon: String?
    let isLoading: Bool
    let action: () -> Void

    /// Creates a primary button.
    ///
    /// - Parameters:
    ///   - title: The button label.
    ///   - icon: Optional SF Symbol name shown before the title.
    ///   - isLoading: When true, shows a spinner and disables interaction.
    ///   - action: The action to perform on tap.
    init(
        _ title: String,
        icon: String? = nil,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.action = action
    }

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xSmall) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    if let icon {
                        Image(systemName: icon)
                            .font(.body.weight(.semibold))
                    }
                    Text(title)
                        .font(AppTypography.bodyBold)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(.white)
            .background(
                isEnabled ? theme.accent : theme.accent.opacity(0.4),
                in: RoundedRectangle(cornerRadius: CornerRadius.medium)
            )
        }
        .disabled(isLoading)
        .accessibilityLabel(title)
    }
}

// MARK: - Preview

#Preview("Primary Button") {
    VStack(spacing: Spacing.medium) {
        PrimaryButton("Start Workout", icon: "figure.strengthtraining.traditional") { }

        PrimaryButton("Test My Max", icon: "bolt.fill") { }

        PrimaryButton("Loading...", isLoading: true) { }

        PrimaryButton("Disabled") { }
            .disabled(true)
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
