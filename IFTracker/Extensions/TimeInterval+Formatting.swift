// TimeInterval+Formatting.swift
// IFTracker
//
// Human-readable formatting helpers for TimeInterval (seconds).

import Foundation

extension TimeInterval {

    // MARK: - Duration strings

    /// Returns a detailed duration string.
    /// Examples:
    ///   - 16.5 hours → "16h 23m"
    ///   - 26 hours   → "1d 2h 0m"
    func fastDurationString() -> String {
        let totalSeconds = Int(self)
        let totalMinutes = totalSeconds / 60
        let minutes = totalMinutes % 60
        let totalHours = totalMinutes / 60

        if totalHours >= 24 {
            let days = totalHours / 24
            let hours = totalHours % 24
            return "\(days)d \(hours)h \(minutes)m"
        } else {
            return "\(totalHours)h \(minutes)m"
        }
    }

    /// Returns a compact duration string showing only the largest unit.
    /// Examples:
    ///   - 16.5 hours → "16h"
    ///   - 26 hours   → "1d"
    func shortDurationString() -> String {
        let totalHours = Int(self) / 3600
        if totalHours >= 24 {
            return "\(totalHours / 24)d"
        } else {
            return "\(totalHours)h"
        }
    }

    /// Returns the interval expressed in hours as a Double.
    /// Example: 57600 seconds → 16.0
    func hoursDouble() -> Double {
        self / 3600
    }
}
