// Typography.swift
// The200Club
//
// Typography tokens using Apple's system fonts.
// We rely on the built-in SF Pro / SF Rounded / SF Mono families
// to keep the app size small and to get automatic Dynamic Type
// scaling, accessibility support, and locale-aware adjustments.
//
// No custom fonts are bundled. If a custom font is ever needed
// (e.g., for a distinctive headline), add it here and update
// the Info.plist.

import SwiftUI

/// Typography tokens that wrap system font styles with our semantic names.
///
/// Every text style uses `.font(AppTypography.xxx)` instead of
/// raw `.font(.title)` so we can adjust the scale in one place.
enum AppTypography {

    // MARK: - Display / Hero

    /// Large display text (splash screen, milestone celebration numbers).
    /// Example: "200" in a giant celebration overlay.
    static let displayLarge: Font = .system(size: 56, weight: .bold, design: .rounded)

    /// Medium display (level number on the home screen, stat highlights).
    static let displayMedium: Font = .system(size: 40, weight: .bold, design: .rounded)

    /// Small display (section hero numbers).
    static let displaySmall: Font = .system(size: 32, weight: .semibold, design: .rounded)

    // MARK: - Headings

    /// Screen title (navigation bar large title equivalent).
    static let title: Font = .title.bold()

    /// Section title within a screen.
    static let title2: Font = .title2.weight(.semibold)

    /// Sub-section or card title.
    static let title3: Font = .title3.weight(.semibold)

    // MARK: - Body

    /// Standard body text.
    static let body: Font = .body

    /// Emphasized body text (callouts, inline highlights).
    static let bodyBold: Font = .body.bold()

    /// Slightly smaller than body, used for descriptions.
    static let callout: Font = .callout

    // MARK: - Supporting

    /// Subheadline (secondary info lines, card subtitles).
    static let subheadline: Font = .subheadline

    /// Bold subheadline (labels next to values).
    static let subheadlineBold: Font = .subheadline.bold()

    /// Footnote (timestamps, metadata, tertiary info).
    static let footnote: Font = .footnote

    /// Caption (legal text, very small annotations).
    static let caption: Font = .caption

    /// Caption 2 (smallest readable text — badge counts, tiny labels).
    static let caption2: Font = .caption2

    // MARK: - Monospaced

    /// Monospaced numbers for timers, rep counts, statistics.
    /// Uses tabular figures so digits don't jump as values change.
    static let monoLarge: Font = .system(size: 48, weight: .bold, design: .monospaced)

    /// Medium monospaced (rest timer, set counter).
    static let monoMedium: Font = .system(size: 32, weight: .semibold, design: .monospaced)

    /// Small monospaced (inline stats, table numbers).
    static let monoSmall: Font = .system(size: 16, weight: .medium, design: .monospaced)

    /// Footnote-sized monospaced (data tables, debug info).
    static let monoFootnote: Font = .system(size: 12, weight: .regular, design: .monospaced)
}
