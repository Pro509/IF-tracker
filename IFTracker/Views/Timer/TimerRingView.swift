// TimerRingView.swift
// IFTracker
//
// Circular progress ring that visualises the current fasting progress.
// Renders a glass backing, a track ring, a coloured progress arc,
// elapsed-time text, percentage, and a small stage-icon pill.

import SwiftUI

struct TimerRingView: View {

    // MARK: - Parameters

    let progress: Double           // 0.0 – 1.0
    let stage: FastingStage
    let elapsedString: String      // e.g. "16h 23m"
    let diameter: CGFloat

    // MARK: - Constants

    private let lineWidth: CGFloat = 14

    // MARK: - Body

    var body: some View {
        ZStack {

            // ── 1. Glass backing circle ────────────────────────────────
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: diameter, height: diameter)

            // ── 2. Track ring ──────────────────────────────────────────
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: lineWidth)
                .frame(width: diameter - lineWidth, height: diameter - lineWidth)

            // ── 3. Progress arc ────────────────────────────────────────
            Circle()
                .trim(from: 0, to: CGFloat(min(progress, 1.0)))
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.stageColor(for: stage),
                            Color.stageColorSecondary(for: stage)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .frame(width: diameter - lineWidth, height: diameter - lineWidth)
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.6), value: progress)

            // ── 4. Centre content ──────────────────────────────────────
            VStack(spacing: 4) {
                Text(elapsedString)
                    .font(.system(size: diameter * 0.14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.3), value: elapsedString)

                Text("\(Int(min(progress, 1.0) * 100))%")
                    .font(.system(size: diameter * 0.08, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.3), value: progress)

                // ── 5. Stage icon pill ─────────────────────────────────
                HStack(spacing: 5) {
                    Image(systemName: stage.icon)
                        .font(.system(size: 13, weight: .semibold))
                    Text(stage.name)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(Color.stageColor(for: stage))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.stageColor(for: stage).opacity(0.4), lineWidth: 1)
                )
                .padding(.top, 4)
                .animation(.easeInOut(duration: 0.4), value: stage.id)
            }
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.appBackground.ignoresSafeArea()

        VStack(spacing: 32) {
            TimerRingView(
                progress: 0.65,
                stage: FastingStage.all[4],   // Autophagy
                elapsedString: "10h 24m",
                diameter: 260
            )

            TimerRingView(
                progress: 0.0,
                stage: FastingStage.all[0],   // Fed State
                elapsedString: "0h 0m",
                diameter: 180
            )
        }
    }
    .preferredColorScheme(.dark)
}
