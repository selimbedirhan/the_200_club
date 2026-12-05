// AppTheme.swift
// The200Club
//
// Defines the theme protocol and the push-up color theme.
//
// Architecture:
//   - `AppColorTheme` is the protocol that every exercise theme conforms to.
//   - `PushUpTheme` is the first (and currently only) concrete theme.
//   - When a new exercise is added (squats, pull-ups, etc.), create a new
//     conforming struct with its own color palette. The rest of the design
//     system uses the protocol, so all components adapt automatically.
//
// The push-up palette from the master prompt (§22):
//   #06141B  Deep Navy    — darkest background, immersive depth
//   #11212D  Dark Slate   — card/surface backgrounds
//   #253745  Charcoal     — secondary surfaces, borders
//   #4A5C6A  Steel        — muted text, icons
//   #9BA8AB  Silver       — secondary text, dividers
//   #CCD0CF  Frost        — light text on dark backgrounds
//
// Light mode inverts the mapping: lightest colors become backgrounds,
// darkest become foreground/accent. Dark mode uses the palette directly.

import SwiftUI

// MARK: - Theme Protocol

/// A color theme that provides semantic colors for the entire app.
///
/// Each exercise program can supply its own theme implementation.
/// The UI always references semantic roles (e.g., `background`, `primary`),
/// never raw hex values, so switching themes is a single assignment.
protocol AppColorTheme: Sendable {

    /// Unique identifier matching `AppSettings.themeId`.
    var id: String { get }

    /// Human-readable name for the settings screen.
    var displayName: String { get }

    // MARK: - Backgrounds

    /// The deepest background color (full-screen behind everything).
    var background: Color { get }

    /// Elevated surface color (cards, sheets, grouped table rows).
    var surface: Color { get }

    /// Secondary surface (nested cards, inner containers).
    var surfaceSecondary: Color { get }

    // MARK: - Foreground / Text

    /// Primary text and icon color (highest contrast).
    var textPrimary: Color { get }

    /// Secondary text (subtitles, captions, timestamps).
    var textSecondary: Color { get }

    /// Tertiary / muted text (placeholders, disabled labels).
    var textTertiary: Color { get }

    // MARK: - Accent / Brand

    /// The main accent color used for buttons, links, active states.
    var accent: Color { get }

    /// A softer version of the accent for backgrounds of accent elements.
    var accentSoft: Color { get }

    // MARK: - Semantic

    /// Success / positive states (workout complete, milestone reached).
    var success: Color { get }

    /// Warning states (approaching limits, fatigue notice).
    var warning: Color { get }

    /// Error / danger states (pain reported, invalid input).
    var danger: Color { get }

    /// Informational states (tips, neutral notices).
    var info: Color { get }

    // MARK: - Dividers & Borders

    /// Thin divider lines between sections.
    var divider: Color { get }

    /// Border color for outlined elements (text fields, cards).
    var border: Color { get }
}

// MARK: - Push-Up Theme (Dark Mode Palette)

/// The push-up theme: a cool navy palette that feels strong, focused,
/// and premium — inspired by the deep blue tones of the master prompt.
struct PushUpTheme: AppColorTheme {

    let id = "pushup"
    let displayName = "Push-Up"

    // Raw palette colors (from §22)
    private static let deepNavy   = Color(hex: 0x06141B)
    private static let darkSlate  = Color(hex: 0x11212D)
    private static let charcoal   = Color(hex: 0x253745)
    private static let steel      = Color(hex: 0x4A5C6A)
    private static let silver     = Color(hex: 0x9BA8AB)
    private static let frost      = Color(hex: 0xCCD0CF)

    // Accent: a teal-blue that pairs with the navy palette.
    // Chosen for strong contrast against both dark and light backgrounds.
    private static let tealAccent      = Color(hex: 0x4FC3F7)
    private static let tealAccentSoft  = Color(hex: 0x4FC3F7).opacity(0.15)

    // --- Dark mode (palette used directly) ---

    var background: Color         { Self.deepNavy }
    var surface: Color            { Self.darkSlate }
    var surfaceSecondary: Color   { Self.charcoal }

    var textPrimary: Color        { Self.frost }
    var textSecondary: Color      { Self.silver }
    var textTertiary: Color       { Self.steel }

    var accent: Color             { Self.tealAccent }
    var accentSoft: Color         { Color(hex: 0x4FC3F7).opacity(0.15) }

    var success: Color            { Color(hex: 0x66BB6A) }  // Green 400
    var warning: Color            { Color(hex: 0xFFA726) }  // Orange 400
    var danger: Color             { Color(hex: 0xEF5350) }  // Red 400
    var info: Color               { Color(hex: 0x42A5F5) }  // Blue 400

    var divider: Color            { Self.charcoal }
    var border: Color             { Self.charcoal }
}

// MARK: - Push-Up Theme Light Mode

/// Light mode variant of the push-up theme.
/// Inverts the palette: lightest colors become backgrounds, darkest
/// become accents and text. The semantic roles stay the same.
struct PushUpThemeLight: AppColorTheme {

    let id = "pushup"
    let displayName = "Push-Up"

    // Light mode uses a clean white/gray base with the navy palette
    // for text and accents — keeping the brand identity.

    var background: Color         { Color(hex: 0xF5F7F8) }  // Very light cool gray
    var surface: Color            { .white }
    var surfaceSecondary: Color   { Color(hex: 0xECEFF1) }  // Light blue-gray

    var textPrimary: Color        { Color(hex: 0x11212D) }  // Dark Slate
    var textSecondary: Color      { Color(hex: 0x4A5C6A) }  // Steel
    var textTertiary: Color       { Color(hex: 0x9BA8AB) }  // Silver

    // Deeper teal for legibility on light backgrounds
    var accent: Color             { Color(hex: 0x0288D1) }  // Blue 700
    var accentSoft: Color         { Color(hex: 0x0288D1).opacity(0.10) }

    var success: Color            { Color(hex: 0x388E3C) }  // Green 700
    var warning: Color            { Color(hex: 0xF57C00) }  // Orange 700
    var danger: Color             { Color(hex: 0xD32F2F) }  // Red 700
    var info: Color               { Color(hex: 0x1976D2) }  // Blue 700

    var divider: Color            { Color(hex: 0xE0E0E0) }
    var border: Color             { Color(hex: 0xCFD8DC) }  // Blue-gray 100
}

// MARK: - Theme Registry

/// Central registry of available themes.
///
/// When a new exercise theme is added, register it here.
/// The app reads `AppSettings.themeId` and resolves it through this enum.
enum ThemeRegistry {

    /// All available themes (for the settings picker).
    static let availableThemes: [(id: String, name: String)] = [
        ("pushup", "Push-Up"),
    ]

    /// Returns the dark-mode theme for the given identifier.
    /// Falls back to `PushUpTheme` if the identifier is unknown.
    static func darkTheme(for id: String) -> any AppColorTheme {
        switch id {
        case "pushup": return PushUpTheme()
        default:       return PushUpTheme()
        }
    }

    /// Returns the light-mode theme for the given identifier.
    static func lightTheme(for id: String) -> any AppColorTheme {
        switch id {
        case "pushup": return PushUpThemeLight()
        default:       return PushUpThemeLight()
        }
    }
}
