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
    let fastStartDate: Date
    let elapsedHours: Double
    let targetDuration: TimeInterval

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
            StageTimelineSheet(
                currentStage: stage,
                fastStartDate: fastStartDate,
                elapsedHours: elapsedHours,
                targetHours: targetDuration / 3600
            )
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

// MARK: - Stage Timeline Sheet

struct StageTimelineSheet: View {

    let currentStage: FastingStage
    let fastStartDate: Date
    let elapsedHours: Double
    let targetHours: Double
    @Environment(\.dismiss) private var dismiss

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()

    /// Stages whose threshold is within the target window.
    /// Only include stages that will be fully reached (threshold < targetHours).
    private var visibleStages: [FastingStage] {
        FastingStage.all.filter { $0.thresholdHours < targetHours }
    }

    private var completionTime: String {
        let date = fastStartDate.addingTimeInterval(targetHours * 3600)
        return timeFormatter.string(from: date)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(visibleStages.enumerated()), id: \.element.id) { _, stage in
                        let nextThresh = nextVisibleThreshold(after: stage)
                        let isCompleted = elapsedHours >= nextThresh
                        let isCurrent = stage.id == currentStage.id
                        let stageTime = fastStartDate.addingTimeInterval(stage.thresholdHours * 3600)

                        StageTimelineRow(
                            stage: stage,
                            stageTime: timeFormatter.string(from: stageTime),
                            isCompleted: isCompleted,
                            isCurrent: isCurrent,
                            isLast: false
                        )
                    }

                    // Fast Complete card
                    FastCompleteRow(
                        completionTime: completionTime,
                        targetHours: Int(targetHours),
                        isCompleted: elapsedHours >= targetHours
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .navigationTitle("Fasting Stages")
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

    /// Returns the threshold of the next visible stage, or targetHours if this is the last visible stage.
    private func nextVisibleThreshold(after stage: FastingStage) -> Double {
        guard let idx = visibleStages.firstIndex(where: { $0.id == stage.id }),
              idx + 1 < visibleStages.count else {
            return targetHours
        }
        return visibleStages[idx + 1].thresholdHours
    }
}

// MARK: - Fast Complete Row

private struct FastCompleteRow: View {
    let completionTime: String
    let targetHours: Int
    let isCompleted: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // Timeline dot (no connecting line after)
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(isCompleted ? Color.green : Color.white.opacity(0.15))
                        .frame(width: 14, height: 14)

                    if isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 26, height: 26)
            }

            // Content card
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(isCompleted ? .green : .white.opacity(0.25))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Fast Complete")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(isCompleted ? .white : .white.opacity(0.5))

                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 11))
                        Text("+\(targetHours)h — \(completionTime)")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.45))
                }

                Spacer()

                if isCompleted {
                    Text("Done")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.8), in: Capsule())
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isCompleted ? Color.green.opacity(0.10) : Color.white.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isCompleted ? Color.green.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
    }
}

// MARK: - Stage Timeline Row

private struct StageTimelineRow: View {
    let stage: FastingStage
    let stageTime: String
    let isCompleted: Bool
    let isCurrent: Bool
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {

            // Timeline connector
            VStack(spacing: 0) {
                // Dot
                ZStack {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 14, height: 14)

                    if isCurrent {
                        Circle()
                            .stroke(Color.stageColor(for: stage).opacity(0.4), lineWidth: 3)
                            .frame(width: 22, height: 22)
                    }

                    if isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 26, height: 26)

                // Connecting line
                if !isLast {
                    Rectangle()
                        .fill(isCompleted ? Color.stageColor(for: stage).opacity(0.4) : Color.white.opacity(0.10))
                        .frame(width: 2)
                }
            }

            // Content card
            VStack(alignment: .leading, spacing: 8) {

                // Header: icon, name, time
                HStack(spacing: 10) {
                    Image(systemName: stage.icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.stageColor(for: stage))
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(stage.name)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(isCurrent ? .white : .white.opacity(isCompleted ? 0.9 : 0.5))

                            if isCompleted {
                                Text("Done")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Color.green.opacity(0.8), in: Capsule())
                            } else if isCurrent {
                                Text("Now")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Color.stageColor(for: stage), in: Capsule())
                            }
                        }

                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.system(size: 11))
                            Text(stage.thresholdHours == 0 ? "Start — \(stageTime)" : "+\(Int(stage.thresholdHours))h — \(stageTime)")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundStyle(.white.opacity(0.45))
                    }

                    Spacer()
                }

                // Description
                Text(stage.shortDescription)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(isCurrent ? 0.7 : 0.4))

                // Expanded detail for current stage
                if isCurrent {
                    Text(stage.detailDescription)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineSpacing(4)
                        .padding(.top, 4)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isCurrent ? Color.stageColor(for: stage).opacity(0.12) : Color.white.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isCurrent ? Color.stageColor(for: stage).opacity(0.3) : Color.clear, lineWidth: 1)
            )
            .padding(.bottom, isLast ? 0 : 6)
        }
    }

    private var dotColor: Color {
        if isCompleted { return Color.stageColor(for: stage) }
        if isCurrent { return Color.stageColor(for: stage) }
        return Color.white.opacity(0.15)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.appBackground.ignoresSafeArea()

        VStack(spacing: 20) {
            StageCardView(
                stage: FastingStage.all[4],     // Autophagy
                nextStageIn: "7h 37m",
                fastStartDate: Date.now.addingTimeInterval(-17 * 3600),
                elapsedHours: 17,
                targetDuration: 16 * 3600
            )

            StageCardView(
                stage: FastingStage.all[2],     // Fat Burning
                nextStageIn: nil,
                fastStartDate: Date.now.addingTimeInterval(-9 * 3600),
                elapsedHours: 9,
                targetDuration: 16 * 3600
            )
        }
        .padding(.horizontal, 24)
    }
    .preferredColorScheme(.dark)
}
