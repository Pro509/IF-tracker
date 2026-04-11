// StageCardView.swift
// IFTracker
//
// Glass card that shows the current fasting stage and the time until the next milestone.
// Tapping the card presents a full-detail sheet.

import SwiftUI

struct StageCardView: View {

    // MARK: - Parameters

    let stage: FastingStage
    let nextStageIn: String?   // e.g. "1h 37m", or nil when at final stage

    // MARK: - State

    @State private var showDetail: Bool = false

    // MARK: - Body

    var body: some View {
        Button {
            showDetail = true
        } label: {
            cardContent
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showDetail) {
            StageDetailSheet(stage: stage)
        }
    }

    // MARK: - Card layout

    private var cardContent: some View {
        VStack(spacing: 10) {
            HStack(spacing: 16) {
                // Stage icon
                Image(systemName: stage.icon)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(Color.stageColor(for: stage))
                    .frame(width: 48, height: 48)
                    .background(
                        Circle()
                            .fill(Color.stageColor(for: stage).opacity(0.15))
                    )

                // Stage name + description
                VStack(alignment: .leading, spacing: 4) {
                    Text(stage.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)

                    Text(stage.shortDescription)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(2)
                }

                Spacer()

                // Chevron hint
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.35))
            }

            // Next milestone row
            if let next = nextStageIn {
                Divider()
                    .background(Color.white.opacity(0.12))

                HStack {
                    Image(systemName: "flag.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.stageColor(for: stage).opacity(0.8))

                    Text("Next milestone in \(next)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))

                    Spacer()
                }
            }
        }
        .padding(18)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.stageColor(for: stage).opacity(0.3), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .animation(.easeInOut(duration: 0.4), value: stage.id)
    }
}

// MARK: - Stage Detail Sheet

struct StageDetailSheet: View {

    let stage: FastingStage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // Icon + name header
                    VStack(spacing: 16) {
                        Image(systemName: stage.icon)
                            .font(.system(size: 72, weight: .light))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        Color.stageColor(for: stage),
                                        Color.stageColorSecondary(for: stage)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )

                        VStack(spacing: 6) {
                            Text(stage.name)
                                .font(.system(size: 28, weight: .bold, design: .rounded))

                            Text("After \(Int(stage.thresholdHours)) hours of fasting")
                                .font(.system(size: 15))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, 8)

                    // Short description badge
                    Text(stage.shortDescription)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.stageColor(for: stage))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.stageColor(for: stage).opacity(0.12), in: Capsule())

                    // Detailed explanation
                    Text(stage.detailDescription)
                        .font(.system(size: 16))
                        .foregroundStyle(.primary.opacity(0.85))
                        .lineSpacing(5)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                }
            }
            .navigationTitle(stage.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.appBackground.ignoresSafeArea()

        VStack(spacing: 20) {
            StageCardView(
                stage: FastingStage.all[4],     // Autophagy
                nextStageIn: "7h 37m"
            )

            StageCardView(
                stage: FastingStage.all[2],     // Fat Burning
                nextStageIn: nil
            )
        }
        .padding(.horizontal, 24)
    }
    .preferredColorScheme(.dark)
}
