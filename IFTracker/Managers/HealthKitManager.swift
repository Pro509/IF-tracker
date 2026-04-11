// HealthKitManager.swift
// IFTracker
//
// Wraps HealthKit access behind async/await, handles the case where HealthKit
// is unavailable (e.g. iPad simulator without HealthKit entitlement), and
// vends convenience query methods used by the timer and analytics flows.

import Foundation
import HealthKit

@Observable
final class HealthKitManager {

    // MARK: - Shared instance

    nonisolated(unsafe) static let shared = HealthKitManager()

    // MARK: - Observable state

    /// True when HKHealthStore is available on this device.
    private(set) var isAvailable: Bool

    /// True after the user has granted at least read access to the requested types.
    private(set) var isAuthorized: Bool = false

    // MARK: - Private internals

    private let store: HKHealthStore?

    // The HealthKit types we read.
    private let readTypes: Set<HKObjectType> = {
        var types: Set<HKObjectType> = []
        if let bodyMass = HKObjectType.quantityType(forIdentifier: .bodyMass) {
            types.insert(bodyMass)
        }
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleep)
        }
        return types
    }()

    // MARK: - Init

    private init() {
        if HKHealthStore.isHealthDataAvailable() {
            self.store = HKHealthStore()
            self.isAvailable = true
        } else {
            self.store = nil
            self.isAvailable = false
        }
    }

    // MARK: - Authorization

    /// Requests HealthKit read access for body mass and sleep analysis.
    /// Throws if the store is unavailable or if the system-level request fails.
    func requestAuthorization() async throws {
        guard let store else {
            throw HKError(.errorHealthDataUnavailable)
        }
        try await store.requestAuthorization(toShare: [], read: readTypes)
        // After requesting, check the status so isAuthorized reflects reality.
        await refreshAuthorizationStatus()
    }

    /// Updates `isAuthorized` based on the current HealthKit permission state.
    @MainActor
    private func refreshAuthorizationStatus() async {
        guard let store else {
            isAuthorized = false
            return
        }
        // We consider authorized if we have at least sharingAuthorized or determined
        // for body mass (the primary type used in the UI).
        if let bodyMassType = HKObjectType.quantityType(forIdentifier: .bodyMass) {
            let status = store.authorizationStatus(for: bodyMassType)
            isAuthorized = status != .notDetermined
        } else {
            isAuthorized = false
        }
    }

    // MARK: - Body Mass

    /// Fetches the most recent body mass sample and returns it in kilograms.
    /// Returns nil if no samples are available or HealthKit is unavailable.
    func fetchLatestWeight() async -> Double? {
        guard let store,
              let bodyMassType = HKObjectType.quantityType(forIdentifier: .bodyMass) else {
            return nil
        }

        let sortDescriptor = NSSortDescriptor(
            key: HKSampleSortIdentifierEndDate,
            ascending: false
        )
        let predicate = HKQuery.predicateForSamples(
            withStart: Date.distantPast,
            end: .now,
            options: .strictEndDate
        )

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: bodyMassType,
                predicate: predicate,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                guard error == nil,
                      let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: nil)
                    return
                }
                let kg = sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
                continuation.resume(returning: kg)
            }
            store.execute(query)
        }
    }

    /// Fetches body mass samples between two dates, returning an array of (date, kg) pairs
    /// sorted chronologically. Used to populate the analytics weight-correlation chart.
    func fetchWeightSamples(from startDate: Date, to endDate: Date) async -> [(date: Date, kg: Double)] {
        guard let store,
              let bodyMassType = HKObjectType.quantityType(forIdentifier: .bodyMass) else {
            return []
        }

        let predicate = HKQuery.predicateForSamples(
            withStart: startDate,
            end: endDate,
            options: .strictStartDate
        )
        let sortDescriptor = NSSortDescriptor(
            key: HKSampleSortIdentifierEndDate,
            ascending: true
        )

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: bodyMassType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                guard error == nil, let samples = samples as? [HKQuantitySample] else {
                    continuation.resume(returning: [])
                    return
                }
                let pairs = samples.map { sample -> (date: Date, kg: Double) in
                    let kg = sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
                    return (date: sample.endDate, kg: kg)
                }
                continuation.resume(returning: pairs)
            }
            store.execute(query)
        }
    }

    // MARK: - Sleep Analysis

    /// Returns the total hours of sleep recorded for the night that precedes `date`.
    ///
    /// The query window is from 6 PM the previous day to 12 PM on `date` — a range
    /// wide enough to capture most sleep patterns including late risers.
    /// Only `.asleepCore`, `.asleepDeep`, `.asleepREM`, and the legacy `.asleep` categories
    /// are counted; time spent awake or in bed is excluded.
    func fetchSleepHours(for date: Date) async -> Double? {
        guard let store,
              let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return nil
        }

        let calendar = Calendar.current

        // Window: 6 PM yesterday → noon today
        guard
            let windowEnd = calendar.date(
                bySettingHour: 12, minute: 0, second: 0, of: date
            ),
            let dayBefore = calendar.date(byAdding: .day, value: -1, to: date),
            let windowStart = calendar.date(
                bySettingHour: 18, minute: 0, second: 0, of: dayBefore
            )
        else { return nil }

        let predicate = HKQuery.predicateForSamples(
            withStart: windowStart,
            end: windowEnd,
            options: .strictStartDate
        )

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                guard error == nil, let samples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: nil)
                    return
                }

                // Filter to asleep stages only.
                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue
                ]

                // Sum non-overlapping asleep intervals.
                // Sort by start, then merge overlapping windows to avoid double-counting
                // when multiple sources (Apple Watch, third-party apps) write the same interval.
                let asleepSamples = samples
                    .filter { asleepValues.contains($0.value) }
                    .sorted { $0.startDate < $1.startDate }

                var totalSeconds: TimeInterval = 0
                var mergeEnd: Date? = nil

                for sample in asleepSamples {
                    if let currentEnd = mergeEnd {
                        if sample.startDate < currentEnd {
                            // Overlapping — extend window if needed.
                            if sample.endDate > currentEnd {
                                totalSeconds += sample.endDate.timeIntervalSince(currentEnd)
                                mergeEnd = sample.endDate
                            }
                        } else {
                            // Gap — start a new window.
                            totalSeconds += sample.endDate.timeIntervalSince(sample.startDate)
                            mergeEnd = sample.endDate
                        }
                    } else {
                        totalSeconds += sample.endDate.timeIntervalSince(sample.startDate)
                        mergeEnd = sample.endDate
                    }
                }

                guard totalSeconds > 0 else {
                    continuation.resume(returning: nil)
                    return
                }

                continuation.resume(returning: totalSeconds / 3600)
            }
            store.execute(query)
        }
    }
}
