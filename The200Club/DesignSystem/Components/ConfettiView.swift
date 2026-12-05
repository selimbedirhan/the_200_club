// ConfettiView.swift
// The200Club
//
// Lightweight, pure-SwiftUI celebration confetti particle burst
// rendered using TimelineView + Canvas.
//
// Automatically disables particle motion when Accessibility "Reduce Motion"
// is enabled.

import SwiftUI

/// Celebratory falling confetti overlay for milestone achievements.
struct ConfettiView: View {

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var startTime = Date()
    private let particles: [ConfettiParticle] = (0..<42).map { ConfettiParticle(index: $0) }

    var body: some View {
        Group {
            if reduceMotion {
                EmptyView()
            } else {
                TimelineView(.animation) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(startTime)
                    Canvas { context, size in
                        let colors = palette
                        for particle in particles {
                            let age = elapsed - particle.delay
                            guard age > 0, age < particle.lifetime else { continue }

                            let progress = age / particle.lifetime
                            let x = particle.startX * size.width
                                + sin(age * particle.swayFrequency + particle.phase) * particle.swayAmplitude
                            let y = -20 + progress * (size.height + 60) * particle.speedMultiplier
                            let opacity = max(0, 1.0 - max(0, (progress - 0.7) / 0.3))

                            var copy = context
                            copy.opacity = opacity
                            copy.translateBy(x: x, y: y)
                            copy.rotate(by: .radians(age * particle.spinSpeed))

                            let rect = CGRect(
                                x: -particle.size / 2,
                                y: -particle.size * 0.35,
                                width: particle.size,
                                height: particle.size * 0.7
                            )
                            let color = colors[particle.colorIndex % colors.count]
                            copy.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(color))
                        }
                    }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }
        }
        .accessibilityHidden(true)
    }

    private var palette: [Color] {
        [
            theme.accent,
            Color(hex: 0xFFD700),
            theme.success,
            Color(hex: 0x42A5F5),
            Color(hex: 0xFFA726)
        ]
    }
}

private struct ConfettiParticle {
    let startX: Double
    let delay: Double
    let lifetime: Double
    let speedMultiplier: Double
    let swayFrequency: Double
    let swayAmplitude: Double
    let phase: Double
    let spinSpeed: Double
    let size: Double
    let colorIndex: Int

    init(index: Int) {
        // Deterministic pseudo-random spread per particle index
        let seed = Double(index) * 1.61803398875
        self.startX = (seed.truncatingRemainder(dividingBy: 1.0))
        self.delay = Double(index % 8) * 0.06
        self.lifetime = 2.6 + Double(index % 5) * 0.35
        self.speedMultiplier = 0.85 + Double(index % 4) * 0.15
        self.swayFrequency = 2.0 + Double(index % 3)
        self.swayAmplitude = 18.0 + Double(index % 4) * 8.0
        self.phase = seed * 6.28
        self.spinSpeed = (index.isMultiple(of: 2) ? 1.0 : -1.0) * (3.0 + Double(index % 4))
        self.size = 7.0 + Double(index % 4) * 2.0
        self.colorIndex = index
    }
}
