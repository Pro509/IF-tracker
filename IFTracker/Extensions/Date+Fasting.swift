// Date+Fasting.swift
// IFTracker
//
// Convenience helpers on Date used throughout the fasting tracker.

import Foundation

extension Date {

    // MARK: - Display labels

    /// Returns a human-readable relative label:
    /// "Today", "Yesterday", or a formatted date string like "Mon, Apr 7".
    func relativeLabel() -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) {
            return "Today"
        } else if calendar.isDateInYesterday(self) {
            return "Yesterday"
        } else {
            let formatter = DateFormatter()
            // "Mon, Apr 7" — no year for dates within the same calendar year.
            if calendar.component(.year, from: self) == calendar.component(.year, from: .now) {
                formatter.dateFormat = "EEE, MMM d"
            } else {
                formatter.dateFormat = "EEE, MMM d, yyyy"
            }
            return formatter.string(from: self)
        }
    }

    /// Returns the time portion formatted as "8:00 PM" (locale-independent 12-hour clock).
    func timeLabel() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        formatter.amSymbol = "AM"
        formatter.pmSymbol = "PM"
        return formatter.string(from: self)
    }

    // MARK: - Calendar helpers

    /// Returns midnight (00:00:00) at the start of the day for this date in the current calendar.
    func startOfDay() -> Date {
        Calendar.current.startOfDay(for: self)
    }

    // MARK: - Testing / preview helpers

    /// Returns a Date that is the given number of hours before now.
    /// Useful for creating preview or test FastingSession objects.
    static func hoursAgo(_ hours: Double) -> Date {
        Date(timeIntervalSinceNow: -hours * 3600)
    }
}
