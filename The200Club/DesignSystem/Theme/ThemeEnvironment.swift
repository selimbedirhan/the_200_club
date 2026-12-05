// ThemeEnvironment.swift
// The200Club
//
// Provides the current theme to the SwiftUI view hierarchy
// via the environment. Any view can read `@Environment(\.theme)`
// to access semantic colors without coupling to a concrete theme.
//
// Usage:
//   1. At the app root, inject `.environment(\.theme, currentTheme)`.
//   2. In any view: `@Environment(\.theme) private var theme`.
//   3. Use `theme.background`, `theme.accent`, etc.

import SwiftUI

// MARK: - Environment Key

private struct ThemeKey: EnvironmentKey {
    /// Default to push-up dark theme so previews work without injection.
    static let defaultValue: any AppColorTheme = PushUpTheme()
}

extension EnvironmentValues {
    /// The current color theme for the app.
    var theme: any AppColorTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

// MARK: - Convenience View Extension

extension View {
    /// Applies the given theme to this view and all of its descendants.
    func appTheme(_ theme: any AppColorTheme) -> some View {
        environment(\.theme, theme)
    }
}
