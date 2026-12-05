// SecondaryButton.swift
// The200Club
//
// A secondary action button — outlined/ghost style.
// Used for less prominent actions alongside a PrimaryButton,
// or as a standalone option when the action isn't critical.
//
// Usage:
//   SecondaryButton("Skip") { skipStep() }
//   SecondaryButton("View History", icon: "clock") { showHistory() }

import SwiftUI

/// An outlined, secondary action button.
struct SecondaryButton: View {

    let title: String
    let icon: String?
    let action: () -> Void

    /// Creates a secondary button.
    ///
    /// - Parameters:
    ///   - title: The button label.
    ///   - icon: Optional SF Symbol name shown before the title.
    ///   - action: The action to perform on tap.
    init(
        _ title: String,
        icon: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xSmall) {
                if let icon {
                    Image(systemName: icon)
                        .font(.body.weight(.medium))
                }
                Text(title)
                    .font(AppTypography.bodyBold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(isEnabled ? theme.accent : theme.accent.opacity(0.4))
            .background(
                theme.accentSoft,
                in: RoundedRectangle(cornerRadius: CornerRadius.medium)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .strokeBorder(
                        isEnabled ? theme.accent.opacity(0.3) : theme.accent.opacity(0.15),
                        lineWidth: 1
                    )
            )
        }
        .accessibilityLabel(title)
    }
}

// MARK: - Preview

#Preview("Secondary Button") {
    VStack(spacing: Spacing.medium) {
        SecondaryButton("View History", icon: "clock") { }

        SecondaryButton("Skip for Now") { }

        SecondaryButton("Disabled") { }
            .disabled(true)
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
