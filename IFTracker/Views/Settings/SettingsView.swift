// SettingsView.swift
// IFTracker
//
// Main settings screen with fasting defaults, notifications, health, data, and about sections.

import SwiftUI
import SwiftData

struct SettingsView: View {

    // MARK: - Queries

    @Query private var allSettings: [UserSettings]
    @Query(sort: \FastingSession.startDate, order: .reverse) private var sessions: [FastingSession]
    @Environment(\.modelContext) private var modelContext

    // MARK: - Computed settings access

    private var settings: UserSettings? { allSettings.first }

    // MARK: - Alert states

    @State private var showDeleteAllConfirm: Bool = false
    @State private var showDeletedToast: Bool = false

    // MARK: - App version

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build   = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    // MARK: - Goal hour options

    private let goalOptions: [(label: String, hours: Int)] = [
        ("14 hours", 14),
        ("16 hours", 16),
        ("18 hours", 18),
        ("20 hours", 20),
        ("24 hours", 24)
    ]

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if let settings {
                    settingsForm(settings: settings)
                } else {
                    ProgressView("Loading…")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
        .overlay(alignment: .bottom) {
            if showDeletedToast {
                ToastView(message: "All history deleted")
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 80)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showDeletedToast)
    }

    // MARK: - Form

    @ViewBuilder
    private func settingsForm(settings: UserSettings) -> some View {
        @Bindable var settings = settings

        Form {

            // ── Fasting Defaults ───────────────────────────────────────
            Section("Fasting Defaults") {
                Picker("Default Goal", selection: Binding(
                    get: { Int(settings.defaultTargetDuration / 3600) },
                    set: { settings.defaultTargetDuration = TimeInterval($0) * 3600 }
                )) {
                    ForEach(goalOptions, id: \.hours) { option in
                        Text(option.label).tag(option.hours)
                    }
                }
                .pickerStyle(.menu)

                Picker("Weight Unit", selection: $settings.weightUnit) {
                    Text("Kilograms (kg)").tag("kg")
                    Text("Pounds (lbs)").tag("lbs")
                }
                .pickerStyle(.menu)
            }

            // ── Notifications ──────────────────────────────────────────
            Section("Notifications") {
                Toggle("Milestone Alerts", isOn: $settings.milestoneNotificationsEnabled)
                    .onChange(of: settings.milestoneNotificationsEnabled) {
                        try? modelContext.save()
                    }

                Toggle("Goal Reached", isOn: $settings.goalNotificationEnabled)
                    .onChange(of: settings.goalNotificationEnabled) {
                        try? modelContext.save()
                    }

                Toggle("Evening Reminder", isOn: $settings.eveningReminderEnabled)
                    .onChange(of: settings.eveningReminderEnabled) { _, newValue in
                        handleReminderToggle(settings: settings, enabled: newValue)
                    }

                if settings.eveningReminderEnabled {
                    DatePicker(
                        "Reminder Time",
                        selection: Binding(
                            get: {
                                var components = DateComponents()
                                components.hour = settings.eveningReminderHour
                                components.minute = settings.eveningReminderMinute
                                return Calendar.current.date(from: components) ?? .now
                            },
                            set: { date in
                                let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
                                settings.eveningReminderHour   = comps.hour   ?? 20
                                settings.eveningReminderMinute = comps.minute ?? 0
                                NotificationManager.shared.scheduleEveningReminder(
                                    hour: settings.eveningReminderHour
                                )
                                try? modelContext.save()
                            }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                }
            }

            // ── Health ─────────────────────────────────────────────────
            Section("Health") {
                NavigationLink {
                    HealthKitSettingsView(settings: settings)
                } label: {
                    HStack {
                        Label("Apple Health", systemImage: "heart.fill")
                            .foregroundStyle(.red)
                        Spacer()
                        Text(HealthKitManager.shared.isAuthorized ? "Connected" : "Not Connected")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // ── Data ───────────────────────────────────────────────────
            Section("Data") {
                // Export CSV
                if let csvData = generateCSV() {
                    ShareLink(
                        item: csvData,
                        preview: SharePreview(
                            "Fasting History",
                            image: Image(systemName: "doc.text")
                        )
                    ) {
                        Label("Export History as CSV", systemImage: "square.and.arrow.up")
                    }
                } else {
                    Label("Export History as CSV", systemImage: "square.and.arrow.up")
                        .foregroundStyle(.secondary)
                        .disabled(true)
                }

                // Delete all
                Button(role: .destructive) {
                    showDeleteAllConfirm = true
                } label: {
                    Label("Delete All History", systemImage: "trash.fill")
                }
                .confirmationDialog(
                    "Delete all fasting history?",
                    isPresented: $showDeleteAllConfirm,
                    titleVisibility: .visible
                ) {
                    Button("Delete All", role: .destructive) {
                        deleteAllSessions()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This action cannot be undone. All \(sessions.count) sessions will be permanently removed.")
                }
            }

            // ── About ──────────────────────────────────────────────────
            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text(appVersion)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Minimum iOS")
                    Spacer()
                    Text("iOS 26")
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Privacy")
                        .font(.system(size: 14, weight: .semibold))
                    Text("IF Tracker stores all data on your device using SwiftData. Health data is read from Apple Health but never transmitted off your device. No analytics, no accounts.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                }
                .padding(.vertical, 4)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.appBackground.ignoresSafeArea())
    }

    // MARK: - Actions

    private func handleReminderToggle(settings: UserSettings, enabled: Bool) {
        if enabled {
            Task {
                let granted = await NotificationManager.shared.requestAuthorization()
                if granted {
                    NotificationManager.shared.scheduleEveningReminder(
                        hour: settings.eveningReminderHour
                    )
                } else {
                    settings.eveningReminderEnabled = false
                }
                try? modelContext.save()
            }
        } else {
            NotificationManager.shared.cancelEveningReminder()
            try? modelContext.save()
        }
    }

    private func deleteAllSessions() {
        for session in sessions {
            modelContext.delete(session)
        }
        try? modelContext.save()
        withAnimation {
            showDeletedToast = true
        }
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            withAnimation {
                showDeletedToast = false
            }
        }
    }

    private func generateCSV() -> String? {
        guard !sessions.isEmpty else { return nil }
        let dateFormatter = ISO8601DateFormatter()
        var lines = ["id,startDate,endDate,targetDuration,duration,wasCompleted,weightKg,sleepHours,notes"]

        for session in sessions {
            let id      = session.id.uuidString
            let start   = dateFormatter.string(from: session.startDate)
            let end     = session.endDate.map { dateFormatter.string(from: $0) } ?? ""
            let target  = String(format: "%.0f", session.targetDuration / 3600)
            let dur     = String(format: "%.2f", session.duration / 3600)
            let comp    = session.wasCompleted ? "true" : "false"
            let weight  = session.weightAtEnd.map { String(format: "%.2f", $0) } ?? ""
            let sleep   = session.sleepHoursNight.map { String(format: "%.2f", $0) } ?? ""
            let notes   = "\"\(session.notes.replacingOccurrences(of: "\"", with: "\"\""))\""
            lines.append("\(id),\(start),\(end),\(target),\(dur),\(comp),\(weight),\(sleep),\(notes)")
        }

        return lines.joined(separator: "\n")
    }
}

// MARK: - Toast

private struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, UserSettings.self, configurations: config)

    let settings = UserSettings.defaultSettings()
    settings.hasCompletedOnboarding = true
    container.mainContext.insert(settings)

    for i in 0..<5 {
        let start = Date.hoursAgo(Double(i) * 24 + 16)
        let session = FastingSession(
            startDate: start,
            endDate: start.addingTimeInterval(16 * 3600),
            targetDuration: 16 * 3600,
            wasCompleted: true
        )
        container.mainContext.insert(session)
    }

    return SettingsView()
        .modelContainer(container)
        .preferredColorScheme(.dark)
}
