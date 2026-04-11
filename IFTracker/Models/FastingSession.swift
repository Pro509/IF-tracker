// FastingSession.swift
// IFTracker
//
// SwiftData model representing a single fasting session.

import Foundation
import SwiftData

@Model
final class FastingSession {

    // MARK: - Persisted properties

    var id: UUID
    var startDate: Date
    var endDate: Date?
    /// The user's target duration in seconds (e.g. 57600 for 16 hours).
    var targetDuration: TimeInterval
    /// Set to true when the session is ended after meeting or exceeding targetDuration.
    var wasCompleted: Bool
    /// Optional notes the user appends when ending a session.
    var notes: String
    /// Body weight in kilograms recorded at the end of the fast (from HealthKit or manual entry).
    var weightAtEnd: Double?
    /// Hours of sleep recorded for the night preceding or during the fast.
    var sleepHoursNight: Double?
    /// Timestamp when the model was first inserted.
    var createdAt: Date

    // MARK: - Initialiser

    init(
        id: UUID = UUID(),
        startDate: Date = .now,
        endDate: Date? = nil,
        targetDuration: TimeInterval = 16 * 3600,
        wasCompleted: Bool = false,
        notes: String = "",
        weightAtEnd: Double? = nil,
        sleepHoursNight: Double? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.targetDuration = targetDuration
        self.wasCompleted = wasCompleted
        self.notes = notes
        self.weightAtEnd = weightAtEnd
        self.sleepHoursNight = sleepHoursNight
        self.createdAt = createdAt
    }

    // MARK: - Computed properties

    /// Elapsed duration of the fast in seconds.
    /// For active sessions this counts from startDate to now; for ended sessions it is fixed.
    var duration: TimeInterval {
        let end = endDate ?? .now
        return max(0, end.timeIntervalSince(startDate))
    }

    /// True when the session has no endDate (i.e. currently running).
    var isActive: Bool {
        endDate == nil
    }

    /// Fraction of targetDuration completed, clamped to 0.0–1.0.
    var progressFraction: Double {
        guard targetDuration > 0 else { return 0 }
        return min(duration / targetDuration, 1.0)
    }

    /// Elapsed time expressed in hours (fractional), used for stage lookups.
    var currentStageHours: Double {
        duration / 3600
    }
}
