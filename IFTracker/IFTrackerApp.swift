// IFTrackerApp.swift
// IFTracker
//
// App entry point. Sets up ModelContainer, resolves onboarding state,
// and presents either ContentView or OnboardingView.

import SwiftUI
import SwiftData

@main
struct IFTrackerApp: App {

    // MARK: - SwiftData container

    let container: ModelContainer = {
        let schema = Schema([FastingSession.self, UserSettings.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }()

    // MARK: - Body

    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
        .modelContainer(container)
    }
}

// MARK: - AppRootView

/// Sits above everything and decides whether to show onboarding or the main app.
/// It fetches (or seeds) UserSettings on first appear.
private struct AppRootView: View {

    @Environment(\.modelContext) private var modelContext
    @Query private var allSettings: [UserSettings]

    /// Derived from the fetched (or newly created) settings row.
    private var settings: UserSettings? { allSettings.first }

    var body: some View {
        Group {
            if let settings {
                if settings.hasCompletedOnboarding {
                    ContentView()
                } else {
                    OnboardingView(settings: settings)
                }
            } else {
                // Nothing persisted yet — show a brief launch screen while we seed.
                ZStack {
                    Color.appBackground.ignoresSafeArea()
                    ProgressView()
                        .tint(.appPurple)
                }
                .onAppear { seedSettingsIfNeeded() }
            }
        }
        .onAppear { seedSettingsIfNeeded() }
        .preferredColorScheme(.dark)
    }

    // MARK: - Helpers

    private func seedSettingsIfNeeded() {
        guard allSettings.isEmpty else { return }
        let fresh = UserSettings.defaultSettings()
        modelContext.insert(fresh)
        try? modelContext.save()
    }
}
