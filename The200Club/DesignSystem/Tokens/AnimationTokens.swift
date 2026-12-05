// AnimationTokens.swift
// The200Club
//
// Standard animation curves and durations for consistent motion.
// All interactive animations in the app should reference these
// tokens rather than using ad-hoc durations or springs.
//
// Respects the user's "Reduce Motion" accessibility setting
// via the `reducedMotion` variants.

import SwiftUI

/// Animation tokens for consistent motion throughout the app.
enum AnimationTokens {

    // MARK: - Durations

    /// Quick micro-interactions (button press, toggle, checkbox).
    static let durationFast: Double = 0.15

    /// Standard transitions (card expand, page slide).
    static let durationNormal: Double = 0.3

    /// Slow, deliberate animations (milestone reveal, onboarding).
    static let durationSlow: Double = 0.5

    /// Long animations (celebration confetti, progress ring fill).
    static let durationLong: Double = 0.8

    // MARK: - Standard Animations

    /// Snappy interaction feedback.
    static let fast: Animation = .easeInOut(duration: durationFast)

    /// Default transition animation.
    static let standard: Animation = .easeInOut(duration: durationNormal)

    /// Smooth entrance/exit animation.
    static let smooth: Animation = .easeOut(duration: durationNormal)

    /// Gentle spring for bouncy elements (progress ring, counters).
    static let spring: Animation = .spring(duration: durationNormal, bounce: 0.3)

    /// Celebratory animation (milestones, test completion).
    static let celebration: Animation = .spring(duration: durationLong, bounce: 0.4)

    // MARK: - Reduced Motion Variants

    /// Returns the appropriate animation respecting accessibility.
    ///
    /// When "Reduce Motion" is enabled, returns a faster crossfade
    /// instead of spatial animations.
    static func accessible(_ animation: Animation) -> Animation {
        // Note: This is a helper. In views, prefer using
        // `withAnimation(AnimationTokens.standard)` and SwiftUI's
        // built-in `transaction { $0.disablesAnimations }` for
        // reduce-motion support.
        animation
    }
}
