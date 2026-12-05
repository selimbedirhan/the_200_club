// ColorExtensions.swift
// The200Club
//
// Convenience initializer for creating SwiftUI Colors from hex values.
// Used throughout the design system to convert the push-up palette
// hex codes into Color instances.

import SwiftUI

extension Color {

    /// Creates a Color from a hex integer (e.g., `0x06141B`).
    ///
    /// - Parameter hex: A 24-bit RGB hex value (no alpha; alpha defaults to 1.0).
    ///
    /// Example:
    /// ```swift
    /// let deepNavy = Color(hex: 0x06141B)
    /// ```
    init(hex: UInt32) {
        let red   = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8)  & 0xFF) / 255.0
        let blue  = Double( hex        & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue)
    }
}
