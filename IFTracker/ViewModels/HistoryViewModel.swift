// HistoryViewModel.swift
// IFTracker
//
// Business logic for the history list screen.
// Views own their own @Query results and pass the array into these pure functions,
// keeping the ViewModel free of stored session data and SwiftData coupling.

import Foundation
import SwiftData

@Observable
final class HistoryViewModel {

    // MARK: - Grouping

    /// Groups an array of sessions into labeled sections for display in a List.
    ///
    /// Sections (in order):
    ///  1. "This Week"  — sessions from the start of the current calendar week
    ///  2. "Last Week"  — sessions from the previous calendar week
    ///  3. "Month YYYY" — older sessions grouped by month-year (e.g. "March 2025")
    ///
    /// Sessions within each group are sorted most-recent first.
    func groupedSessions(
        _ sessions: [FastingSession]
    ) -> [(label: String, sessions: [FastingSession])] {

        let calendar = Calendar.current
        let now = Date.now

        guard let thisWeekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start,
              let lastWeekStart = calendar.date(byAdding: .weekOfYear, value: -1, to: thisWeekStart),
              let lastWeekEnd   = calendar.date(byAdding: .second, value: -1, to: thisWeekStart)
        else {
            // Fallback: return everything as a single group.
            return sessions.isEmpty
                ? []
                : [("All Sessions", sessions.sorted { $0.startDate > $1.startDate })]
        }

        var thisWeek:   [FastingSession] = []
        var lastWeek:   [FastingSession] = []
        var olderByKey: [String: [FastingSession]] = [:]

        let monthFormatter = DateFormatter()
        monthFormatter.dateFormat = "MMMM yyyy"

        for session in sessions {
            if session.startDate >= thisWeekStart {
                thisWeek.append(session)
            } else if session.startDate >= lastWeekStart && session.startDate <= lastWeekEnd {
                lastWeek.append(session)
            } else {
                let key = monthFormatter.string(from: session.startDate)
                olderByKey[key, default: []].append(session)
            }
        }

        // Sort within each section newest first.
        let sort: (FastingSession, FastingSession) -> Bool = { $0.startDate > $1.startDate }

        var result: [(label: String, sessions: [FastingSession])] = []

        if !thisWeek.isEmpty {
            result.append(("This Week", thisWeek.sorted(by: sort)))
        }
        if !lastWeek.isEmpty {
            result.append(("Last Week", lastWeek.sorted(by: sort)))
        }

        // Sort monthly buckets chronologically (newest month first).
        let sortedMonthKeys = olderByKey.keys.sorted { lhs, rhs in
            // Parse back to Date for reliable sorting.
            let lDate = monthFormatter.date(from: lhs) ?? .distantPast
            let rDate = monthFormatter.date(from: rhs) ?? .distantPast
            return lDate > rDate
        }
        for key in sortedMonthKeys {
            if let sessions = olderByKey[key] {
                result.append((key, sessions.sorted(by: sort)))
            }
        }

        return result
    }

    // MARK: - Deletion

    /// Deletes a single session from the persistent store.
    func delete(session: FastingSession, context: ModelContext) {
        context.delete(session)
        try? context.save()
    }

    // MARK: - Statistics

    /// Returns the mean duration of completed sessions (those with an endDate).
    /// Returns 0 if no completed sessions are in the array.
    func averageDuration(of sessions: [FastingSession]) -> TimeInterval {
        let completed = sessions.filter { $0.endDate != nil }
        guard !completed.isEmpty else { return 0 }
        let total = completed.reduce(0.0) { $0 + $1.duration }
        return total / Double(completed.count)
    }

    // MARK: - Streak calculation

    /// Counts the number of consecutive calendar days ending on (or including) today
    /// on which the user completed at least one fast.
    ///
    /// A "completed" fast is one where `wasCompleted == true`.
    /// Days are expressed in the current calendar's timezone.
    func currentStreak(from sessions: [FastingSession]) -> Int {
        let calendar = Calendar.current
        let completedDays = completedDaySet(from: sessions, calendar: calendar)
        guard !completedDays.isEmpty else { return 0 }

        var streak = 0
        var checkDate = calendar.startOfDay(for: .now)

        // Walk backwards from today while there is a completed fast for that day.
        while completedDays.contains(checkDate) {
            streak += 1
            guard let previousDay = calendar.date(
                byAdding: .day,
                value: -1,
                to: checkDate
            ) else { break }
            checkDate = previousDay
        }

        return streak
    }

    /// Returns the longest run of consecutive completed days in the session history.
    func longestStreak(from sessions: [FastingSession]) -> Int {
        let calendar = Calendar.current
        let completedDays = completedDaySet(from: sessions, calendar: calendar)
        guard !completedDays.isEmpty else { return 0 }

        // Sort the dates and walk through them looking for gaps.
        let sortedDays = completedDays.sorted()
        var longest = 1
        var current = 1

        for i in 1 ..< sortedDays.count {
            let previous = sortedDays[i - 1]
            let this     = sortedDays[i]
            if let expectedNext = calendar.date(byAdding: .day, value: 1, to: previous),
               expectedNext == this {
                current += 1
                longest = max(longest, current)
            } else {
                current = 1
            }
        }

        return longest
    }

    // MARK: - Private helpers

    /// Returns the set of calendar-day start-dates on which the user completed a fast.
    private func completedDaySet(
        from sessions: [FastingSession],
        calendar: Calendar
    ) -> Set<Date> {
        let dayStarts = sessions
            .filter { $0.wasCompleted }
            .map { calendar.startOfDay(for: $0.startDate) }
        return Set(dayStarts)
    }
}
