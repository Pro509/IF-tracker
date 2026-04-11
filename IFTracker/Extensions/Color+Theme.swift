// Color+Theme.swift
// IFTracker
//
// App-wide color palette and gradient helpers.
// All colours are defined programmatically so the file compiles without an Asset Catalog entry.

import SwiftUI

extension Color {

    // MARK: - Brand colours

    /// Primary app accent: a vivid purple.
    static let appPurple = Color(red: 0.5, green: 0.2, blue: 0.9)

    /// App background: a near-black with a very slight warm tint.
    static let appBackground = Color(red: 0.07, green: 0.07, blue: 0.10)

    /// Secondary surface colour used for cards and sheets.
    static let appSurface = Color(red: 0.12, green: 0.12, blue: 0.17)

    /// Subtle border / separator colour.
    static let appBorder = Color(white: 1.0, opacity: 0.08)

    // MARK: - Stage colours

    /// Returns the primary (leading) colour associated with the given fasting stage.
    static func stageColor(for stage: FastingStage) -> Color {
        color(named: stage.gradientColors.first ?? "gray")
    }

    /// Returns the secondary (trailing) colour associated with the given fasting stage.
    static func stageColorSecondary(for stage: FastingStage) -> Color {
        color(named: stage.gradientColors.last ?? "gray")
    }

    // MARK: - Internal colour-name resolver

    /// Resolves a colour by the simple name strings stored in `FastingStage.gradientColors`.
    private static func color(named name: String) -> Color {
        switch name {
        case "gray":        return Color(white: 0.55)
        case "gray.2":      return Color(white: 0.40)
        case "blue":        return Color(red: 0.20, green: 0.45, blue: 0.95)
        case "indigo":      return Color(red: 0.35, green: 0.25, blue: 0.90)
        case "orange":      return Color(red: 1.00, green: 0.55, blue: 0.10)
        case "yellow":      return Color(red: 1.00, green: 0.85, blue: 0.00)
        case "red":         return Color(red: 0.95, green: 0.18, blue: 0.18)
        case "purple":      return Color(red: 0.65, green: 0.15, blue: 0.85)
        case "green":       return Color(red: 0.15, green: 0.80, blue: 0.40)
        case "teal":        return Color(red: 0.10, green: 0.75, blue: 0.75)
        default:            return Color(white: 0.55)
        }
    }
}

// MARK: - Gradient helpers

extension LinearGradient {

    /// Returns a linear gradient that represents the given fasting stage (top-to-bottom).
    static func stageGradient(for stage: FastingStage) -> LinearGradient {
        LinearGradient(
            colors: [
                .stageColor(for: stage),
                .stageColorSecondary(for: stage)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// A gentle background gradient used behind the main timer ring.
    static var appBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [Color.appBackground, Color(red: 0.04, green: 0.04, blue: 0.08)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
