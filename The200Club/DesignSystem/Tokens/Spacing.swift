// Spacing.swift
// The200Club
//
// Spacing tokens on a 4-point grid.
// Using a consistent spacing scale prevents "magic numbers" in layouts
// and makes the UI feel cohesive. Every padding, gap, or margin in the
// app should use one of these values.
//
// The 4-pt grid is the standard for iOS design:
//   - Apple's own HIG uses multiples of 4 or 8 for spacing.
//   - It aligns cleanly to Retina pixel grids (2x, 3x).

import CoreGraphics

/// Spacing tokens for consistent layout throughout the app.
enum Spacing {

    /// 2pt — Hairline spacing (icon-to-label tight pairs).
    static let xxxSmall: CGFloat = 2

    /// 4pt — Minimal internal padding (compact labels, inline badges).
    static let xxSmall: CGFloat = 4

    /// 8pt — Default tight spacing (between related elements in a row).
    static let xSmall: CGFloat = 8

    /// 12pt — Medium-tight spacing (stack items, form fields).
    static let small: CGFloat = 12

    /// 16pt — Standard spacing (section padding, default gaps).
    static let medium: CGFloat = 16

    /// 20pt — Comfortable spacing (between sections on the same screen).
    static let large: CGFloat = 20

    /// 24pt — Generous spacing (card padding, hero element spacing).
    static let xLarge: CGFloat = 24

    /// 32pt — Section breaks (between major screen regions).
    static let xxLarge: CGFloat = 32

    /// 40pt — Large visual breaks.
    static let xxxLarge: CGFloat = 40

    /// 48pt — Very large spacing (hero images, onboarding illustrations).
    static let huge: CGFloat = 48

    /// 64pt — Extreme spacing (splash/onboarding top margins).
    static let massive: CGFloat = 64
}
