// HistoryRowView.swift
// IFTracker
//
// A single row in the history list representing one fasting session.

import SwiftUI
import SwiftData

struct HistoryRowView: View {

    // MARK: - Parameters

    let session: FastingSession

    // MARK: - Computed

    private var tintColor: Color {
        session.wasCompleted ? .green : .orange
    }

    private var highestStage: FastingStage {
        FastingStage.stage(for: session.currentStageHours)
    }

    private var dateLabel: String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        if calendar.isDateInToday(session.startDate) {
            return "Today · \(session.startDate.timeLabel())"
        } else if calendar.isDateInYesterday(session.startDate) {
            return "Yesterday · \(session.startDate.timeLabel())"
        } else {
            formatter.dateFormat = "EEE, MMM d"
            return formatter.string(from: session.startDate)
        }
    }

    private var progressWidth: CGFloat {
        CGFloat(session.progressFraction)
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: 14) {

            // ── Leading: completion indicator ──────────────────────────
            ZStack {
                Circle()
                    .fill(tintColor.opacity(0.15))
                    .frame(width: 40, height: 40)

                Image(systemName: session.wasCompleted ? "checkmark.circle.fill" : "circle.dotted")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(tintColor)
            }

            // ── Centre: date + stage reached ───────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(dateLabel)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))

                HStack(spacing: 4) {
                    Image(systemName: highestStage.icon)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.stageColor(for: highestStage))
                    Text("Reached: \(highestStage.name)")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }

            Spacer()

            // ── Trailing: duration + progress bar ─────────────────────
            VStack(alignment: .trailing, spacing: 6) {
                Text(session.duration.fastDurationString())
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(tintColor)

                // Thin progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.white.opacity(0.10))
                            .frame(height: 5)

                        RoundedRectangle(cornerRadius: 3)
                            .fill(tintColor)
                            .frame(width: geo.size.width * progressWidth, height: 5)
                    }
                }
                .frame(width: 60, height: 5)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tintColor.opacity(0.15), lineWidth: 1)
        )
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, configurations: config)

    let completed = FastingSession(
        startDate: .hoursAgo(18),
        endDate: Date.now,
        targetDuration: 16 * 3600,
        wasCompleted: true
    )
    let partial = FastingSession(
        startDate: .hoursAgo(10),
        endDate: Date.now,
        targetDuration: 16 * 3600,
        wasCompleted: false
    )
    container.mainContext.insert(completed)
    container.mainContext.insert(partial)

    return ZStack {
        Color.appBackground.ignoresSafeArea()
        VStack(spacing: 12) {
            HistoryRowView(session: completed)
            HistoryRowView(session: partial)
        }
        .padding(20)
    }
    .preferredColorScheme(.dark)
}
