// HealthKitSettingsView.swift
// IFTracker
//
// Detail settings screen for managing HealthKit integration.

import SwiftUI
import SwiftData

struct HealthKitSettingsView: View {

    // MARK: - Settings binding

    @Bindable var settings: UserSettings
    @Environment(\.modelContext) private var modelContext

    // MARK: - State

    @State private var isRequestingAuth: Bool = false
    @State private var authError: String? = nil
    @State private var showSettingsAlert: Bool = false

    private var hkManager: HealthKitManager { HealthKitManager.shared }

    // MARK: - Body

    var body: some View {
        List {

            // ── Status section ─────────────────────────────────────────
            Section {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(statusColor.opacity(0.15))
                            .frame(width: 44, height: 44)
                        Image(systemName: statusIcon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(statusColor)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(statusTitle)
                            .font(.system(size: 16, weight: .semibold))
                        Text(statusSubtitle)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 6)
            } header: {
                Text("Connection Status")
            }

            // ── Data types section ─────────────────────────────────────
            Section {
                DataTypeRow(
                    icon: "scalemass.fill",
                    iconColor: .blue,
                    title: "Body Weight",
                    description: "Recorded at the end of each fast"
                )
                DataTypeRow(
                    icon: "moon.zzz.fill",
                    iconColor: .indigo,
                    title: "Sleep Analysis",
                    description: "Night before or during the fast"
                )
            } header: {
                Text("Data We Read")
            } footer: {
                Text("IF Tracker only reads data from Apple Health. It never writes to Health or shares data with third parties.")
            }

            // ── Connect / Disconnect ───────────────────────────────────
            Section {
                if !hkManager.isAvailable {
                    Text("Apple Health is not available on this device.")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)

                } else if hkManager.isAuthorized && settings.healthKitEnabled {
                    // Disconnect
                    Button(role: .destructive) {
                        settings.healthKitEnabled = false
                        try? modelContext.save()
                    } label: {
                        Label("Disconnect Apple Health", systemImage: "xmark.circle.fill")
                    }

                } else {
                    // Connect
                    Button {
                        Task { await connectHealthKit() }
                    } label: {
                        HStack {
                            Label("Connect Apple Health", systemImage: "heart.fill")
                            Spacer()
                            if isRequestingAuth {
                                ProgressView().scaleEffect(0.8)
                            }
                        }
                    }
                    .disabled(isRequestingAuth)

                    if let error = authError {
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                    }
                }

                // Open Settings deep link (shown if previously denied)
                if hkManager.isAvailable && !hkManager.isAuthorized {
                    Button {
                        showSettingsAlert = true
                    } label: {
                        Label("Open iOS Settings", systemImage: "gear")
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Actions")
            }

            // ── Privacy section ────────────────────────────────────────
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Your data stays on this device", systemImage: "lock.shield.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)

                    Text("IF Tracker reads health data only to show you personalised insights. This data is stored locally in SwiftData and is never transmitted to any server.")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                }
                .padding(.vertical, 6)
            } header: {
                Text("Privacy")
            }
        }
        .navigationTitle("Apple Health")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Open Settings", isPresented: $showSettingsAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("To grant Health access, go to Settings > Privacy & Security > Health > IFTracker.")
        }
    }

    // MARK: - Status helpers

    private var statusColor: Color {
        if !hkManager.isAvailable    { return .gray }
        if hkManager.isAuthorized    { return .green }
        return .orange
    }

    private var statusIcon: String {
        if !hkManager.isAvailable    { return "xmark.circle" }
        if hkManager.isAuthorized    { return "checkmark.circle.fill" }
        return "exclamationmark.circle.fill"
    }

    private var statusTitle: String {
        if !hkManager.isAvailable    { return "Not Available" }
        if hkManager.isAuthorized    { return "Connected" }
        return "Not Connected"
    }

    private var statusSubtitle: String {
        if !hkManager.isAvailable    { return "HealthKit is not supported on this device" }
        if hkManager.isAuthorized    { return "Reading weight and sleep data" }
        return "Tap below to connect Apple Health"
    }

    // MARK: - Actions

    private func connectHealthKit() async {
        isRequestingAuth = true
        authError = nil
        do {
            try await hkManager.requestAuthorization()
            settings.healthKitEnabled = true
            try? modelContext.save()
        } catch {
            authError = "Could not connect. You may need to enable access in iOS Settings > Health."
        }
        isRequestingAuth = false
    }
}

// MARK: - Data Type Row

private struct DataTypeRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                Text(description)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "eye.fill")
                .font(.system(size: 12))
                .foregroundStyle(.secondary.opacity(0.5))
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserSettings.self, configurations: config)
    let settings = UserSettings.defaultSettings()
    container.mainContext.insert(settings)

    return NavigationStack {
        HealthKitSettingsView(settings: settings)
    }
    .modelContainer(container)
    .preferredColorScheme(.dark)
}
