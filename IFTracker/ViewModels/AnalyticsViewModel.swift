// AnalyticsViewModel.swift
// IFTracker
//
// Provides processed data structures for the Analytics screen.
// All heavy computation is performed on the passed-in session array so
// views can feed @Query results directly without extra fetches.

import Foundation

@Observable
final class AnalyticsViewModel {

    // MARK: - Time range picker

    enum TimeRange: String, CaseIterable, Identifiable {
        case week    = "7D"
        case month   = "30D"
        case quarter = "90D"

        var id: String { rawValue }

        /// Number of calendar days in this range.
        var days: Int {
            switch self {
            case .week:    return 7
            case .month:   return 30
            case .quarter: return 90
            }
        }
    }

    var selectedRange: TimeRange = .week

    // MARK: - Data point model

    struct DurationDataPoint: Identifiable {
        var id: Date { date }
        var date: Date
        /// Fast duration expressed in hours (0 when no fast was recorded on that day).
        var hours: Double
        /// True when at least one fast on this day was marked wasCompleted.
        var completed: Bool
    }

    // MARK: - Bar / line chart data

    /// Returns one `DurationDataPoint` per calendar day over the selected range.
    ///
    /// Days with no recorded fasts have `hours == 0` and `completed == false`.
    /// When multiple sessions exist on the same day the longest one is used.
    func durationData(from sessions: [FastingSession]) -> [DurationDataPoint] {
        let calendar = Calendar.current
        let today    = calendar.startOfDay(for: .now)
        let days     = selectedRange.days

        // Build a lookup: day-start → sessions on that day.
        var sessionsByDay: [Date: [FastingSession]] = [:]
        for session in sessions {
            // Include any session that has ended within the range.
            let dayStart = calendar.startOfDay(for: session.startDate)
            sessionsByDay[dayStart, default: []].append(session)
        }

        // Produce one point per day from (today - days + 1) to today.
        var points: [DurationDataPoint] = []
        for offset in stride(from: -(days - 1), through: 0, by: 1) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else {
                continue
            }
            let daySessions = sessionsByDay[day] ?? []
            let longestSession = daySessions
                .filter { $0.endDate != nil }
                .max(by: { $0.duration < $1.duration })

            let hours     = longestSession.map { $0.duration / 3600 } ?? 0
            let completed = daySessions.contains { $0.wasCompleted }

            points.append(DurationDataPoint(date: day, hours: hours, completed: completed))
        }

        return points
    }

    // MARK: - Completion statistics

    /// Returns the fraction (0.0–1.0) of sessions in the selected range that were completed.
    func completionRate(from sessions: [FastingSession]) -> Double {
        let ranged = sessionsInRange(sessions)
        guard !ranged.isEmpty else { return 0 }
        let completed = ranged.filter { $0.wasCompleted }.count
        return Double(completed) / Double(ranged.count)
    }

    /// Returns the absolute count of completed sessions in the selected range.
    func completedCount(from sessions: [FastingSession]) -> Int {
        sessionsInRange(sessions).filter { $0.wasCompleted }.count
    }

    // MARK: - Weight correlation chart

    /// Merges session data with weight samples to produce a day-by-day correlation dataset.
    ///
    /// Each element says: on this date, what was the user's weight, and did they fast?
    /// Days that have a weight sample but no session get `fasted == false`.
    /// Weight samples are averaged per day when multiple readings exist.
    func correlationData(
        sessions: [FastingSession],
        weights: [(date: Date, kg: Double)]
    ) -> [(date: Date, weight: Double, fasted: Bool)] {

        let calendar = Calendar.current

        // Build a set of days on which the user had at least one completed fast.
        let fastedDays: Set<Date> = Set(
            sessions
                .filter { $0.wasCompleted }
                .map { calendar.startOfDay(for: $0.startDate) }
        )

        // Average weight per day.
        var weightsByDay: [Date: [Double]] = [:]
        for sample in weights {
            let day = calendar.startOfDay(for: sample.date)
            weightsByDay[day, default: []].append(sample.kg)
        }

        // Produce output — one entry per day that has a weight reading.
        let result = weightsByDay.map { (day, kgs) -> (date: Date, weight: Double, fasted: Bool) in
            let avgWeight = kgs.reduce(0, +) / Double(kgs.count)
            let fasted    = fastedDays.contains(day)
            return (date: day, weight: avgWeight, fasted: fasted)
        }
        .sorted { $0.date < $1.date }

        return result
    }

    // MARK: - Private helpers

    /// Filters sessions to only those whose startDate falls within the selected time range.
    private func sessionsInRange(_ sessions: [FastingSession]) -> [FastingSession] {
        let cutoff = Date.now.addingTimeInterval(
            -Double(selectedRange.days) * 24 * 3600
        )
        return sessions.filter { $0.startDate >= cutoff }
    }
}
