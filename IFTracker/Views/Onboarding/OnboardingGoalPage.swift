// OnboardingGoalPage.swift
// IFTracker
//
// Second onboarding page: lets the user pick their fasting goal duration.

import SwiftUI

struct OnboardingGoalPage: View {

    // MARK: - Dependencies

    @Binding var selectedDuration: TimeInterval
    let onNext: (TimeInterval) -> Void

    // MARK: - Goal options

    fileprivate struct GoalOption: Identifiable {
        let id: Int         // hours
        let label: String
        let description: String
        let isCustom: Bool

        static let presets: [GoalOption] = [
            GoalOption(id: 14, label: "14h", description: "Beginner friendly",   isCustom: false),
            GoalOption(id: 16, label: "16h", description: "Most popular",        isCustom: false),
            GoalOption(id: 18, label: "18h", description: "Intermediate",        isCustom: false),
            GoalOption(id: 20, label: "20h", description: "Advanced",            isCustom: false),
            GoalOption(id: 24, label: "24h", description: "Extended / OMAD",     isCustom: false),
            GoalOption(id: -1, label: "Custom", description: "Set your own goal",isCustom: true)
        ]
    }

    // MARK: - Local state

    @State private var selectedHours: Int = 16
    @State private var isCustom: Bool = false
    @State private var customHours: Int = 18

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {

            // Title block
            VStack(spacing: 8) {
                Text("What's your fasting goal?")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text("You can change this any time in Settings.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 52)
            .padding(.horizontal, 28)

            // Goal cards
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(GoalOption.presets) { option in
                        GoalCard(
                            option: option,
                            isSelected: option.isCustom
                                ? isCustom
                                : (!isCustom && selectedHours == option.id),
                            customHours: $customHours,
                            onTap: {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    if option.isCustom {
                                        isCustom = true
                                    } else {
                                        isCustom = false
                                        selectedHours = option.id
                                    }
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }

            // Continue button
            Button {
                let hours = isCustom ? customHours : selectedHours
                let duration = TimeInterval(hours) * 3600
                selectedDuration = duration
                onNext(duration)
            } label: {
                Text("Continue")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.appPurple)
            .controlSize(.large)
            .padding(.horizontal, 32)
            .padding(.bottom, 56)
            .padding(.top, 8)
        }
    }
}

// MARK: - Goal Card

private struct GoalCard: View {

    let option: OnboardingGoalPage.GoalOption
    let isSelected: Bool
    @Binding var customHours: Int
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    // Hours badge
                    Text(option.label)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? .white : .white.opacity(0.9))
                        .frame(width: 72, alignment: .leading)

                    // Description
                    Text(option.description)
                        .font(.system(size: 15))
                        .foregroundStyle(isSelected ? .white.opacity(0.9) : .white.opacity(0.6))

                    Spacer()

                    // Checkmark
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)

                // Custom stepper — only shown when custom is selected
                if option.isCustom && isSelected {
                    Divider()
                        .background(.white.opacity(0.2))

                    HStack {
                        Text("Hours:")
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.8))

                        Spacer()

                        Stepper(
                            "\(customHours)h",
                            value: $customHours,
                            in: 13...72
                        )
                        .tint(.white)
                        .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                }
            }
        }
        .buttonStyle(.plain)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isSelected
                      ? AnyShapeStyle(Color.appPurple.opacity(0.35))
                      : AnyShapeStyle(.ultraThinMaterial))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    isSelected ? Color.white.opacity(0.4) : Color.white.opacity(0.1),
                    lineWidth: 1
                )
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isSelected)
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

        OnboardingGoalPage(
            selectedDuration: .constant(16 * 3600),
            onNext: { _ in }
        )
    }
    .preferredColorScheme(.dark)
}
