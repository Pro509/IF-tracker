// UserSettings.swift
// IFTracker
//
// SwiftData model that stores all user-configurable preferences.
// Intended to be a singleton row — query with a limit of 1 and insert if absent.

import Foundation
import SwiftData

@Model
final class UserSettings {

    // MARK: - Persisted properties

    /// The default fasting target chosen by the user (seconds). Default = 16 hours.
    var defaultTargetDuration: TimeInterval

    /// Whether HealthKit integration is enabled by the user.
    var healthKitEnabled: Bool

    /// Hour (0–23) at which the daily evening reminder fires.
    var eveningReminderHour: Int

    /// Minute (0–59) at which the daily evening reminder fires.
    var eveningReminderMinute: Int

    /// Whether the evening reminder notification is active.
    var eveningReminderEnabled: Bool

    /// Whether milestone (stage transition) notifications are enabled.
    var milestoneNotificationsEnabled: Bool

    /// Whether goal-reached notification is enabled.
    var goalNotificationEnabled: Bool

    /// Preferred weight unit: "kg" or "lbs".
    var weightUnit: String

    /// Name of the user's chosen 16:8 / 18:6 / OMAD / custom protocol label.
    var fastingProtocol: String

    /// Whether to show elapsed time on the lock screen live activity (future feature flag).
    var liveActivityEnabled: Bool

    /// App accent / theme color name stored as a string key (matches Color+Theme palette).
    var themeColorName: String

    /// Whether the user has completed the initial onboarding flow.
    var hasCompletedOnboarding: Bool

    /// Timestamp this settings row was created (helps detect fresh installs).
    var createdAt: Date

    // MARK: - Initialiser

    init(
        defaultTargetDuration: TimeInterval = 16 * 3600,
        healthKitEnabled: Bool = true,
        eveningReminderHour: Int = 20,
        eveningReminderMinute: Int = 0,
        eveningReminderEnabled: Bool = false,
        milestoneNotificationsEnabled: Bool = true,
        goalNotificationEnabled: Bool = true,
        weightUnit: String = "kg",
        fastingProtocol: String = "16:8",
        liveActivityEnabled: Bool = false,
        themeColorName: String = "appPurple",
        hasCompletedOnboarding: Bool = false,
        createdAt: Date = .now
    ) {
        self.defaultTargetDuration = defaultTargetDuration
        self.healthKitEnabled = healthKitEnabled
        self.eveningReminderHour = eveningReminderHour
        self.eveningReminderMinute = eveningReminderMinute
        self.eveningReminderEnabled = eveningReminderEnabled
        self.milestoneNotificationsEnabled = milestoneNotificationsEnabled
        self.goalNotificationEnabled = goalNotificationEnabled
        self.weightUnit = weightUnit
        self.fastingProtocol = fastingProtocol
        self.liveActivityEnabled = liveActivityEnabled
        self.themeColorName = themeColorName
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = createdAt
    }

    // MARK: - Factory

    /// Returns a new UserSettings instance populated with sensible defaults.
    /// Use this to seed the database on first launch.
    static func defaultSettings() -> UserSettings {
        UserSettings()
    }
}
