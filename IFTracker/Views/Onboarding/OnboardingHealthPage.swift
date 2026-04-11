// OnboardingHealthPage.swift
// IFTracker
//
// Third and final onboarding page: introduces HealthKit integration.

import SwiftUI

struct OnboardingHealthPage: View {

    // MARK: - Dependencies

    let onComplete: () -> Void

    // MARK: - State

    @State private var isRequesting: Bool = false
    @State private var authError: String? = nil
    @State private var iconBounce: CGFloat = 0

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Glass card
            VStack(spacing: 24) {

                // Hero icon
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 100))
                    .foregroundStyle(.purple, .pink.opacity(0.8))
                    .offset(y: iconBounce)
                    .onAppear {
                        withAnimation(
                            .easeInOut(duration: 1.6)
                            .repeatForever(autoreverses: true)
                        ) {
                            iconBounce = -6
                        }
                    }

                // Title + subtitle
                VStack(spacing: 10) {
                    Text("Connect Health Data")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text("IF Tracker reads weight and sleep from Apple Health to show you how fasting affects your body. This data never leaves your device.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                // What we read
                VStack(spacing: 10) {
                    HealthDataRow(icon: "scalemass.fill",    color: .blue,   label: "Body Weight",  detail: "Track body composition changes")
                    HealthDataRow(icon: "moon.zzz.fill",     color: .indigo, label: "Sleep",        detail: "See how fasting affects sleep quality")
                }

                // Error message if auth fails
                if let error = authError {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundStyle(.red.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
            }
            .padding(28)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 24)

            Spacer()
            Spacer()

            // Buttons
            VStack(spacing: 14) {
                // Connect button
                Button {
                    Task { await requestHealthKit() }
                } label: {
                    HStack(spacing: 8) {
                        if isRequesting {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.85)
                        }
                        Text(isRequesting ? "Connecting…" : "Connect Apple Health")
                            .font(.system(size: 18, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.appPurple)
                .controlSize(.large)
                .disabled(isRequesting)

                // Skip button
                Button("Skip for Now") {
                    onComplete()
                }
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 56)
        }
    }

    // MARK: - Actions

    private func requestHealthKit() async {
        isRequesting = true
        authError = nil
        do {
            try await HealthKitManager.shared.requestAuthorization()
        } catch {
            authError = "Could not connect to Apple Health. You can enable this later in Settings."
        }
        isRequesting = false
        // Proceed to the main app regardless of the outcome.
        // The user can enable HealthKit later.
        try? await Task.sleep(for: .milliseconds(300))
        onComplete()
    }
}

// MARK: - Health Data Row

private struct HealthDataRow: View {
    let icon: String
    let color: Color
    let label: String
    let detail: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer()

            Image(systemName: "lock.fill")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        LinearGradient(
            colors: [.purple.opacity(0.7), .blue.opacity(0.5), .teal.opacity(0.3)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()

        OnboardingHealthPage(onComplete: {})
    }
    .preferredColorScheme(.dark)
}
