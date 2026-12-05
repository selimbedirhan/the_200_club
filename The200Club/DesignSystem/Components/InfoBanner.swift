// InfoBanner.swift
// The200Club
//
// A contextual banner for displaying messages to the user:
// tips, warnings, errors, or informational notices.
// Uses semantic colors from the theme for each severity level.
//
// Usage:
//   InfoBanner(.info, "Rest day — recovery is part of the process.")
//   InfoBanner(.warning, "You reported mild fatigue. Volume adjusted.")
//   InfoBanner(.success, "Workout complete! 6 sets, 48 reps.")

import SwiftUI

/// Severity level for the info banner.
enum BannerSeverity {
    case info
    case success
    case warning
    case danger
}

/// A themed banner for contextual messages.
struct InfoBanner: View {

    let severity: BannerSeverity
    let message: String
    let icon: String?

    /// Creates an info banner.
    ///
    /// - Parameters:
    ///   - severity: The visual severity (info, success, warning, danger).
    ///   - message: The message text.
    ///   - icon: Optional SF Symbol override. Defaults to a severity-appropriate icon.
    init(
        _ severity: BannerSeverity,
        _ message: String,
        icon: String? = nil
    ) {
        self.severity = severity
        self.message = message
        self.icon = icon
    }

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.small) {
            Image(systemName: resolvedIcon)
                .font(.body)
                .foregroundStyle(severityColor)
                .frame(width: 24, alignment: .center)

            Text(message)
                .font(AppTypography.subheadline)
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(Spacing.small)
        .background(
            severityColor.opacity(0.10),
            in: RoundedRectangle(cornerRadius: CornerRadius.medium)
        )
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .strokeBorder(severityColor.opacity(0.25), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(severityLabel): \(message)")
    }

    // MARK: - Helpers

    private var resolvedIcon: String {
        if let icon { return icon }
        switch severity {
        case .info:    return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .danger:  return "xmark.octagon.fill"
        }
    }

    private var severityColor: Color {
        switch severity {
        case .info:    return theme.info
        case .success: return theme.success
        case .warning: return theme.warning
        case .danger:  return theme.danger
        }
    }

    private var severityLabel: String {
        // These are accessibility-only labels; kept as-is because they
        // map to standardized VoiceOver alert semantics. Localized in
        // the .xcstrings if needed for non-Latin-script languages.
        switch severity {
        case .info:    return "Information"
        case .success: return "Success"
        case .warning: return "Warning"
        case .danger:  return "Error"
        }
    }
}

// MARK: - Preview

#Preview("Info Banners") {
    VStack(spacing: Spacing.small) {
        InfoBanner(.info, "Rest day — recovery is part of the process.")
        InfoBanner(.success, "Workout complete! 6 sets, 48 reps total.")
        InfoBanner(.warning, "You reported mild fatigue. Volume has been adjusted.")
        InfoBanner(.danger, "Pain reported. Training paused for safety. Please rest.")
    }
    .padding()
    .background(Color(hex: 0x06141B))
    .appTheme(PushUpTheme())
}
