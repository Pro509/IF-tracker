// OnboardingWelcomePage.swift
// IFTracker
//
// First onboarding page: hero icon, app name, tagline, and a "Get Started" button.

import SwiftUI

struct OnboardingWelcomePage: View {

    // MARK: - Dependencies

    let onNext: () -> Void

    // MARK: - Animation state

    @State private var iconScale: CGFloat = 0.6
    @State private var iconOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var buttonOpacity: Double = 0

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Glass card containing hero content
            VStack(spacing: 28) {

                // Hero icon
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 120, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(iconScale)
                    .opacity(iconOpacity)

                // App name + tagline
                VStack(spacing: 10) {
                    Text("IF Tracker")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Track your fast. Understand your body.")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
                .opacity(textOpacity)

                // Feature highlights
                VStack(spacing: 14) {
                    WelcomeFeatureRow(
                        icon: "flame.fill",
                        color: .orange,
                        text: "Track every stage of your fast in real time"
                    )
                    WelcomeFeatureRow(
                        icon: "chart.bar.fill",
                        color: .blue,
                        text: "Visualise your history with beautiful charts"
                    )
                    WelcomeFeatureRow(
                        icon: "heart.fill",
                        color: .red,
                        text: "Connect Apple Health to see the bigger picture"
                    )
                }
                .opacity(textOpacity)
            }
            .padding(32)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 24)

            Spacer()
            Spacer()

            // "Get Started" button
            Button(action: onNext) {
                Text("Get Started")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.appPurple)
            .controlSize(.large)
            .padding(.horizontal, 32)
            .padding(.bottom, 56)
            .opacity(buttonOpacity)
        }
        .onAppear { animateIn() }
    }

    // MARK: - Animation

    private func animateIn() {
        withAnimation(.spring(response: 0.7, dampingFraction: 0.7).delay(0.1)) {
            iconScale = 1.0
            iconOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.35)) {
            textOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.4).delay(0.55)) {
            buttonOpacity = 1.0
        }
    }
}

// MARK: - Feature Row

private struct WelcomeFeatureRow: View {
    let icon: String
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32)

            Text(text)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.leading)

            Spacer()
        }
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

        OnboardingWelcomePage(onNext: {})
    }
    .preferredColorScheme(.dark)
}
