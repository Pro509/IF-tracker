// NotificationManager.swift
// IFTracker
//
// Schedules and cancels all local notifications for the fasting tracker.
// Milestone notifications fire when the user reaches each meaningful fasting stage.
// An optional daily evening reminder prompts the user to start their nightly fast.

import Foundation
import UserNotifications

@MainActor
final class NotificationManager {

    // MARK: - Shared instance

    nonisolated(unsafe) static let shared = NotificationManager()

    // MARK: - Notification identifier constants

    private enum ID {
        static let fatBurning    = "iftracker.stage.fat_burning"
        static let ketosis       = "iftracker.stage.ketosis"
        static let autophagy     = "iftracker.stage.autophagy"
        static let goalReached   = "iftracker.goal.reached"
        static let deepKetosis   = "iftracker.stage.deep_ketosis"
        static let eveningRemind = "iftracker.evening.reminder"
    }

    // MARK: - Init

    private init() {}

    // MARK: - Authorization

    /// Requests notification authorization (.alert, .sound, .badge).
    /// Returns true if the user grants permission.
    func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    // MARK: - Fast milestone notifications

    /// Schedules notifications for each fasting milestone that has not yet passed.
    ///
    /// Milestones scheduled:
    ///  - 8 h  Fat Burning
    ///  - 12 h Ketosis Begins
    ///  - 16 h Autophagy (also fires as "Goal Reached" when target == 16 h)
    ///  - 24 h Deep Ketosis
    ///  - At targetDuration if it doesn't coincide with an above milestone.
    ///
    /// Any milestone whose fire date is in the past is silently skipped.
    func scheduleFastNotifications(startDate: Date, targetDuration: TimeInterval) {
        let center = UNUserNotificationCenter.current()

        // Define each milestone: (identifier, thresholdHours, title, body)
        let milestones: [(id: String, hours: Double, title: String, body: String)] = [
            (
                ID.fatBurning,
                8,
                "Fat Burning Activated 🔥",
                "Your liver glycogen is depleted. Your body is now burning fat for fuel."
            ),
            (
                ID.ketosis,
                12,
                "Ketosis Begins ⚡",
                "Ketone bodies are entering your bloodstream. Your brain is switching fuel sources."
            ),
            (
                ID.autophagy,
                16,
                "Autophagy Activated ♻️",
                "Cellular cleanup is underway. Your cells are recycling damaged components."
            ),
            (
                ID.deepKetosis,
                24,
                "Deep Ketosis 🧠",
                "Your brain is now running primarily on ketones. Peak metabolic flexibility."
            )
        ]

        let now = Date.now
        let targetHours = targetDuration / 3600

        for milestone in milestones {
            let fireDate = startDate.addingTimeInterval(milestone.hours * 3600)
            guard fireDate > now else { continue }  // Skip past milestones

            let content = UNMutableNotificationContent()
            content.title = milestone.title
            content.body = milestone.body
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: fireDate
            )
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: false
            )
            let request = UNNotificationRequest(
                identifier: milestone.id,
                content: content,
                trigger: trigger
            )
            center.add(request)
        }

        // Schedule goal-reached notification if it doesn't coincide with a milestone.
        let goalFireDate = startDate.addingTimeInterval(targetDuration)
        let milestoneFiresToo = milestones.contains { abs($0.hours - targetHours) < 0.01 }

        if goalFireDate > now && !milestoneFiresToo {
            let content = UNMutableNotificationContent()
            content.title = "Fast Complete! 🎉"
            content.body = String(
                format: "You've completed your %.0f-hour fast. Amazing work!",
                targetHours
            )
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: goalFireDate
            )
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: false
            )
            let request = UNNotificationRequest(
                identifier: ID.goalReached,
                content: content,
                trigger: trigger
            )
            center.add(request)
        }

        // If the goal IS 16 h, supplement the autophagy notification body with the "goal" message.
        // (Autophagy fires at exactly the goal; we rely on that single notification.)
    }

    /// Cancels all scheduled fast-specific and goal notifications.
    func cancelAllFastNotifications() {
        let identifiers = [
            ID.fatBurning,
            ID.ketosis,
            ID.autophagy,
            ID.goalReached,
            ID.deepKetosis
        ]
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    // MARK: - Evening reminder

    /// Schedules a daily repeating notification at the given hour (24-hour) and minute 0.
    /// Replaces any existing evening reminder.
    func scheduleEveningReminder(hour: Int) {
        cancelEveningReminder()

        let content = UNMutableNotificationContent()
        content.title = "Time to Start Your Fast 🌙"
        content.body = "Close the kitchen and begin your intermittent fast for tonight."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: components,
            repeats: true
        )
        let request = UNNotificationRequest(
            identifier: ID.eveningRemind,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    /// Removes the pending daily evening reminder.
    func cancelEveningReminder() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [ID.eveningRemind])
    }
}
