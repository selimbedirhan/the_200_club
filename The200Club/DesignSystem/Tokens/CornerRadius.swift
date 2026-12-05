// CornerRadius.swift
// The200Club
//
// Corner radius tokens for consistent rounding across the UI.
// Matches iOS design conventions — cards at 12–16pt, buttons at 10–12pt,
// with a pill shape for tags and small badges.

import CoreGraphics

/// Corner radius tokens.
enum CornerRadius {

    /// 6pt — Subtle rounding (inline badges, small chips).
    static let small: CGFloat = 6

    /// 10pt — Buttons, text fields, compact cards.
    static let medium: CGFloat = 10

    /// 14pt — Standard cards, sheets, grouped sections.
    static let large: CGFloat = 14

    /// 20pt — Large cards, modal bottoms.
    static let xLarge: CGFloat = 20

    /// Maximum rounding — creates a pill/capsule shape.
    /// Use `.infinity` with `clipShape(Capsule())` for true pills;
    /// this value works for `RoundedRectangle(cornerRadius:)` on
    /// elements with constrained height.
    static let pill: CGFloat = 100
}
