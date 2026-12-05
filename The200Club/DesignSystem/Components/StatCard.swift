// StatCard.swift
// The200Club
//
// A compact card that displays a labeled statistic.
// Used on the home screen, progress screen, and profile to show
// key metrics like current level, streak, total workouts, etc.
//
// Usage:
//   StatCard(title: "Level", value: "13", icon: "chart.bar.fill")
//   StatCard(title: "Streak", value: "12 weeks", icon: "flame.fill", tint: .orange)

import SwiftUI

/// A compact card displaying a single statistic with a title and icon.
struct StatCard: View {

    let title: String
    let value: String
    let icon: String
    let tint: Color?

    /// Creates a stat card.
    ///
    /// - Parameters:
    ///   - title: The label (e.g., "Level", "Streak").
    ///   - value: The displayed value (e.g., "13", "12 weeks").
    ///   - icon: SF Symbol name for the leading icon.
    ///   - tint: Optional tint color for the icon. Defaults to the theme accent.
    init(
        title: String,
        value: String,
        icon: String,
        tint: Color? = nil
    ) {
        self.title = title
        self.value = value
        self.icon = icon
        self.tint = tint
    }

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.xxSmall) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(tint ?? theme.accent)

                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Text(value)
                .font(AppTypography.title3)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.small)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: CornerRadius.large))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

// MARK: - Preview

#Preview("Stat Cards") {
    LazyVGrid(
        columns: [.init(.flexible()), .init(.flexible())],
        spacing: Spacing.small
    ) {
        StatCard(title: "Level", value: "13", icon: "chart.bar.fill")
        StatCard(title: "Streak", value: "12 wk", icon: "flame.fill", tint: .orange)
        StatCard(title: "Current Max", value: "63", icon: "arrow.up.right")
        StatCard(title: "Workouts", value: "47", icon: "checkmark.circle.fill", tint: .green)
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
