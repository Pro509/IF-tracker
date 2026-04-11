// SessionDetailView.swift
// IFTracker
//
// Full-detail view for a single fasting session, accessible from HistoryView.

import SwiftUI
import SwiftData

struct SessionDetailView: View {

    // MARK: - Parameters

    @Bindable var session: FastingSession
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var showDeleteConfirm: Bool = false

    // MARK: - Computed

    private var stagesReached: [FastingStage] {
        let hours = session.currentStageHours
        return FastingStage.all.filter { $0.thresholdHours <= hours }
    }

    private var completionColor: Color {
        session.wasCompleted ? .green : .orange
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                // ── 1. Summary card ────────────────────────────────────
                DetailCard {
                    VStack(spacing: 14) {
                        // Status badge
                        HStack {
                            Image(systemName: session.wasCompleted ? "checkmark.seal.fill" : "clock.badge.exclamationmark.fill")
                                .foregroundStyle(completionColor)
                            Text(session.wasCompleted ? "Goal Completed" : "Partial Fast")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(completionColor)
                            Spacer()
                        }

                        Divider().background(Color.white.opacity(0.1))

                        // Time rows
                        DetailRow(label: "Started",  value: fullDateTimeString(session.startDate))
                        if let end = session.endDate {
                            DetailRow(label: "Ended",    value: fullDateTimeString(end))
                        }
                        DetailRow(
                            label: "Duration",
                            value: session.duration.fastDurationString()
                        )
                        DetailRow(
                            label: "Goal",
                            value: session.targetDuration.fastDurationString()
                        )

                        // Progress bar
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Progress")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.45))

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.white.opacity(0.10))
                                        .frame(height: 10)
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(completionColor)
                                        .frame(width: geo.size.width * CGFloat(session.progressFraction), height: 10)
                                }
                            }
                            .frame(height: 10)
                        }
                    }
                }

                // ── 2. Fasting journey ─────────────────────────────────
                DetailCard {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Fasting Journey", icon: "map.fill")

                        // Horizontal stage timeline
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 0) {
                                ForEach(FastingStage.all) { stage in
                                    let reached = stagesReached.contains(stage)
                                    StageTimelineDot(stage: stage, reached: reached)

                                    if stage.id < FastingStage.all.count - 1 {
                                        Rectangle()
                                            .fill(reached ? Color.stageColor(for: stage) : Color.white.opacity(0.12))
                                            .frame(width: 28, height: 3)
                                    }
                                }
                            }
                            .padding(.vertical, 8)
                        }
                    }
                }

                // ── 3. Health data card ────────────────────────────────
                DetailCard {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Health Data", icon: "heart.fill")

                        if session.weightAtEnd != nil || session.sleepHoursNight != nil {
                            if let weight = session.weightAtEnd {
                                DetailRow(label: "Weight",
                                          value: String(format: "%.1f kg", weight))
                            }
                            if let sleep = session.sleepHoursNight {
                                DetailRow(label: "Sleep last night",
                                          value: String(format: "%.1f hours", sleep))
                            }
                        } else {
                            HStack {
                                Image(systemName: "heart.slash")
                                    .foregroundStyle(.white.opacity(0.25))
                                Text("No health data recorded")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                        }
                    }
                }

                // ── 4. Notes card ──────────────────────────────────────
                DetailCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Notes", icon: "note.text")

                        TextEditor(text: $session.notes)
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.8))
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 90)
                            .overlay(alignment: .topLeading) {
                                if session.notes.isEmpty {
                                    Text("Add a note about this fast…")
                                        .font(.system(size: 15))
                                        .foregroundStyle(.white.opacity(0.25))
                                        .padding(.top, 8)
                                        .padding(.leading, 4)
                                        .allowsHitTesting(false)
                                }
                            }
                    }
                }

                // ── 5. Delete button ───────────────────────────────────
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete This Session", systemImage: "trash.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .controlSize(.large)
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .navigationTitle(session.startDate.relativeLabel())
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Delete this fast?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                modelContext.delete(session)
                try? modelContext.save()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This fasting session will be permanently removed from your history.")
        }
    }

    // MARK: - Helpers

    private func fullDateTimeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Subviews

private struct DetailCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

private struct SectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.secondary)
    }
}

private struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.45))
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
    }
}

private struct StageTimelineDot: View {
    let stage: FastingStage
    let reached: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(reached
                          ? Color.stageColor(for: stage).opacity(0.25)
                          : Color.white.opacity(0.06))
                    .frame(width: 40, height: 40)

                Image(systemName: stage.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(reached ? Color.stageColor(for: stage) : Color.white.opacity(0.2))
            }

            Text("\(Int(stage.thresholdHours))h")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(reached ? .white.opacity(0.7) : .white.opacity(0.2))
        }
        .frame(width: 48)
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, configurations: config)

    let session = FastingSession(
        startDate: .hoursAgo(17),
        endDate: Date.now,
        targetDuration: 16 * 3600,
        wasCompleted: true,
        notes: "Felt great today, had lots of energy.",
        weightAtEnd: 78.4,
        sleepHoursNight: 7.5
    )
    container.mainContext.insert(session)

    return NavigationStack {
        SessionDetailView(session: session)
    }
    .modelContainer(container)
    .preferredColorScheme(.dark)
}
