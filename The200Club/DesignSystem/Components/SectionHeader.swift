// SectionHeader.swift
// The200Club
//
// A reusable section header with a title and optional trailing action.
// Used throughout the app to introduce content sections with a consistent
// style.
//
// Usage:
//   SectionHeader("This Week")
//   SectionHeader("Recent Tests", action: "See All") { showAllTests() }

import SwiftUI

/// A section header with a title and an optional trailing action link.
struct SectionHeader: View {

    let title: String
    let actionTitle: String?
    let action: (() -> Void)?

    /// Creates a section header.
    ///
    /// - Parameters:
    ///   - title: The section title.
    ///   - action: Optional trailing action label (e.g., "See All").
    ///   - onAction: Closure called when the action is tapped.
    init(
        _ title: String,
        action actionTitle: String? = nil,
        onAction action: (() -> Void)? = nil
    ) {
        self.title = title
        self.actionTitle = actionTitle
        self.action = action
    }

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(AppTypography.title3)
                .foregroundStyle(theme.textPrimary)

            Spacer()

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(theme.accent)
                }
            }
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Preview

#Preview("Section Headers") {
    VStack(spacing: Spacing.xLarge) {
        SectionHeader("This Week")

        SectionHeader("Recent Tests", action: "See All") { }

        SectionHeader("Statistics", action: "Details") { }
    }
    .padding(.vertical)
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
