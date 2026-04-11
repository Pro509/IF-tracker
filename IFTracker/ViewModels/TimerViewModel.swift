// TimerViewModel.swift
// IFTracker
//
// Central ViewModel that drives the live fasting timer screen.
// Uses @Observable so SwiftUI views invalidate only when needed.
// Elapsed time is always derived from the stored startDate so it
// survives app restarts, background, and backgrounded timer ticks.

import Foundation
import SwiftData

@Observable
final class TimerViewModel {

    // MARK: - Active session

    /// The currently running fast, or nil when no fast is in progress.
    private(set) var activeSession: FastingSession?

    // MARK: - Timer machinery

    /// A 1-second repeating timer that triggers view refreshes.
    /// Because `elapsedSeconds` is computed from `activeSession.startDate`,
    /// we only need the timer to poke SwiftUI into re-evaluating.
    private var timer: Timer?

    /// A monotonically incrementing tick counter. Observing views access
    /// `elapsedSeconds` and `currentStage`, which use this counter to
    /// appear to change each second without storing redundant state.
    private var tickCount: Int = 0

    // MARK: - Computed timer properties

    /// Elapsed seconds since the fast started, or 0 if no active session.
    var elapsedSeconds: Double {
        _ = tickCount  // Ensure this property re-evaluates each tick.
        guard let session = activeSession else { return 0 }
        return max(0, Date.now.timeIntervalSince(session.startDate))
    }

    /// Elapsed hours (fractional) — convenience for stage lookups.
    var elapsedHours: Double {
        elapsedSeconds / 3600
    }

    /// The biological fasting stage the user is currently in.
    var currentStage: FastingStage {
        FastingStage.stage(for: elapsedHours)
    }

    /// The next stage to reach, or nil if at the final stage.
    var nextStage: FastingStage? {
        FastingStage.nextStage(after: elapsedHours)
    }

    /// Hours remaining until the next stage threshold, or nil.
    var hoursUntilNextStage: Double? {
        FastingStage.hoursUntilNext(from: elapsedHours)
    }

    /// Fraction of the target duration completed, clamped to 0–1.
    var progressFraction: Double {
        guard let session = activeSession, session.targetDuration > 0 else { return 0 }
        return min(elapsedSeconds / session.targetDuration, 1.0)
    }

    /// Human-readable elapsed time: "16h 23m" or "1d 2h 14m".
    var formattedElapsed: String {
        elapsedSeconds.fastDurationString()
    }

    /// Human-readable target: "16h" or "1d".
    var formattedGoal: String {
        guard let session = activeSession else { return "—" }
        return session.targetDuration.shortDurationString()
    }

    // MARK: - Session management

    /// Starts a new fasting session.
    ///
    /// - Parameters:
    ///   - startDate: When the fast began (allows back-dating).
    ///   - targetDuration: The user's goal in seconds.
    ///   - context: The active SwiftData ModelContext.
    func startFast(
        startDate: Date,
        targetDuration: TimeInterval,
        context: ModelContext
    ) {
        // Guard: don't start if a session is already active.
        guard activeSession == nil else { return }

        let session = FastingSession(
            startDate: startDate,
            targetDuration: targetDuration
        )
        context.insert(session)

        do {
            try context.save()
        } catch {
            // Roll back the insert so the UI stays consistent.
            context.delete(session)
            return
        }

        activeSession = session
        startTimer()

        NotificationManager.shared.scheduleFastNotifications(
            startDate: startDate,
            targetDuration: targetDuration
        )
    }

    /// Ends the active fast, snapshots HealthKit data, and persists the result.
    func endFast(context: ModelContext) async {
        guard let session = activeSession else { return }

        let endTime = Date.now
        session.endDate = endTime
        session.wasCompleted = elapsedSeconds >= session.targetDuration

        // Snapshot HealthKit data in the background before saving.
        let hkManager = HealthKitManager.shared
        if hkManager.isAvailable && hkManager.isAuthorized {
            async let weightTask = hkManager.fetchLatestWeight()
            async let sleepTask  = hkManager.fetchSleepHours(for: endTime)
            let (weight, sleep) = await (weightTask, sleepTask)
            session.weightAtEnd     = weight
            session.sleepHoursNight = sleep
        }

        do {
            try context.save()
        } catch {
            // Revert end so the session stays "active" and the user can retry.
            session.endDate      = nil
            session.wasCompleted = false
            session.weightAtEnd  = nil
            return
        }

        NotificationManager.shared.cancelAllFastNotifications()
        stopTimer()
        activeSession = nil
    }

    /// Permanently deletes the active fast without saving a history record.
    func cancelFast(context: ModelContext) {
        guard let session = activeSession else { return }
        context.delete(session)
        try? context.save()

        NotificationManager.shared.cancelAllFastNotifications()
        stopTimer()
        activeSession = nil
    }

    // MARK: - Session restoration

    /// Queries the database for any session without an endDate and restores it.
    ///
    /// If multiple orphaned sessions are found (shouldn't happen, but defensive),
    /// all but the most-recent are ended immediately.
    func loadActiveSession(context: ModelContext) {
        let descriptor = FetchDescriptor<FastingSession>(
            predicate: #Predicate { $0.endDate == nil },
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )

        guard let sessions = try? context.fetch(descriptor) else { return }

        if sessions.isEmpty {
            activeSession = nil
            return
        }

        // Restore the most recent session.
        activeSession = sessions.first

        // Clean up any additional orphans (defensive: treat them as auto-completed).
        if sessions.count > 1 {
            for orphan in sessions.dropFirst() {
                orphan.endDate      = Date.now
                orphan.wasCompleted = false
            }
            try? context.save()
        }

        startTimer()
    }

    // MARK: - Timer helpers

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(
            withTimeInterval: 1.0,
            repeats: true
        ) { [weak self] _ in
            self?.tickCount += 1
        }
        // Ensure the timer fires even when scroll views are tracking.
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Cleanup

    deinit {
        stopTimer()
    }
}
