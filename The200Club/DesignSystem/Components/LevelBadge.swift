// LevelBadge.swift
// The200Club
//
// A compact badge showing the user's current level.
// Displayed on the home screen, profile, and calendar.
// The color and icon adapt to the phase/level range.
//
// Usage:
//   LevelBadge(level: 13, phaseName: "Strength Builder")

import SwiftUI

/// A compact badge displaying the user's current level.
struct LevelBadge: View {

    let level: Int
    let phaseName: String?

    /// Creates a level badge.
    ///
    /// - Parameters:
    ///   - level: The current level (1–40).
    ///   - phaseName: Optional phase name shown below the level.
    init(level: Int, phaseName: String? = nil) {
        self.level = level
        self.phaseName = phaseName
    }

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: Spacing.xxxSmall) {
            ZStack {
                Circle()
                    .fill(badgeColor.gradient)
                    .frame(width: 56, height: 56)

                Text("\(level)")
                    .font(AppTypography.title2)
                    .foregroundStyle(.white)
            }

            if let phaseName {
                Text(phaseName)
                    .font(AppTypography.caption2)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Level \(level)" + (phaseName.map { ", \($0)" } ?? ""))
    }

    /// Badge color based on level range (reflects training phase).
    private var badgeColor: Color {
        switch level {
        case 1...6:    return Color(hex: 0x42A5F5)  // Blue — Foundation
        case 7...12:   return Color(hex: 0x26A69A)  // Teal — Building
        case 13...20:  return Color(hex: 0x66BB6A)  // Green — Strength
        case 21...28:  return Color(hex: 0xFFA726)  // Orange — Advanced
        case 29...36:  return Color(hex: 0xEF5350)  // Red — Elite
        case 37...40:  return Color(hex: 0xFFD700)  // Gold — Master
        default:       return theme.accent
        }
    }
}

// MARK: - Preview

#Preview("Level Badges") {
    HStack(spacing: Spacing.medium) {
        LevelBadge(level: 3, phaseName: "Foundation")
        LevelBadge(level: 13, phaseName: "Strength")
        LevelBadge(level: 29, phaseName: "Elite")
        LevelBadge(level: 40, phaseName: "Master")
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
