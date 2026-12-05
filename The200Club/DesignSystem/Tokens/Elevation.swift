// Elevation.swift
// The200Club
//
// Shadow tokens for creating depth/elevation in the UI.
// In dark mode, shadows are barely visible (the dark background
// absorbs them), so we also use surface color differentiation
// for elevation. In light mode, shadows become more important.

import SwiftUI

/// Shadow/elevation tokens.
enum Elevation {

    /// No shadow — flat elements on the background.
    static let none: ShadowStyle = .drop(color: .clear, radius: 0, x: 0, y: 0)

    /// Subtle lift — cards resting on a surface.
    static let low: ShadowStyle = .drop(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)

    /// Medium elevation — floating elements, popovers.
    static let medium: ShadowStyle = .drop(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)

    /// High elevation — modals, action sheets.
    static let high: ShadowStyle = .drop(color: .black.opacity(0.18), radius: 16, x: 0, y: 8)
}
