// OnboardingView.swift
// IFTracker
//
// Full-screen paged onboarding flow shown on first launch.
// Three pages guide the user through the app concept, goal selection, and HealthKit consent.

import SwiftUI
import SwiftData

struct OnboardingView: View {

    // MARK: - Dependencies

    @Bindable var settings: UserSettings
    @Environment(\.modelContext) private var modelContext

    // MARK: - State

    @State private var currentPage: Int = 0
    /// Target duration in seconds. Default: 16 hours.
    @State private var targetDuration: TimeInterval = 16 * 3600
    @State private var healthKitConnected: Bool = false

    // MARK: - Body

    var body: some View {
        ZStack {
            // Stage-tinted animated background gradient
            LinearGradient(
                colors: [
                    .purple.opacity(0.70),
                    .blue.opacity(0.50),
                    .teal.opacity(0.30)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.6), value: currentPage)

            TabView(selection: $currentPage) {
                OnboardingWelcomePage(onNext: {
                    withAnimation { currentPage = 1 }
                })
                .tag(0)

                OnboardingGoalPage(
                    selectedDuration: $targetDuration,
                    onNext: { duration in
                        targetDuration = duration
                        withAnimation { currentPage = 2 }
                    }
                )
                .tag(1)

                OnboardingHealthPage(onComplete: {
                    completeOnboarding()
                })
                .tag(2)
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))
        }
    }

    // MARK: - Completion

    private func completeOnboarding() {
        settings.defaultTargetDuration = targetDuration
        settings.hasCompletedOnboarding = true
        try? modelContext.save()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: FastingSession.self, UserSettings.self,
        configurations: config
    )
    let settings = UserSettings.defaultSettings()
    container.mainContext.insert(settings)
    return OnboardingView(settings: settings)
        .modelContainer(container)
}
