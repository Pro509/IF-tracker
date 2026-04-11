// AnalyticsView.swift
// IFTracker
//
// Top-level analytics screen: streak, duration chart, completion rate,
// and (when HealthKit is authorised) a health correlation section.

import SwiftUI
import SwiftData
import Charts

struct AnalyticsView: View {

    // MARK: - Queries & environment

    @Query(sort: \FastingSession.startDate, order: .reverse) private var sessions: [FastingSession]
    @Query private var allSettings: [UserSettings]

    // MARK: - View model

    @State private var viewModel = AnalyticsViewModel()

    // MARK: - HealthKit weight samples

    @State private var weightSamples: [(date: Date, kg: Double)] = []

    // MARK: - Computed

    private var settings: UserSettings? { allSettings.first }
    private var targetDuration: TimeInterval { settings?.defaultTargetDuration ?? 16 * 3600 }

    private var completionRate: Double {
        viewModel.completionRate(from: sessions)
    }

    private var completedCount: Int {
        viewModel.completedCount(from: sessions)
    }

    private var totalSessions: Int {
        let ranged = sessions.filter {
            $0.startDate >= Date.now.addingTimeInterval(-Double(viewModel.selectedRange.days) * 86400)
        }
        return ranged.count
    }

    private var avgDuration: TimeInterval {
        let ranged = sessions.filter {
            $0.startDate >= Date.now.addingTimeInterval(-Double(viewModel.selectedRange.days) * 86400)
            && $0.endDate != nil
        }
        guard !ranged.isEmpty else { return 0 }
        return ranged.reduce(0) { $0 + $1.duration } / Double(ranged.count)
    }

    private var hkAuthorized: Bool {
        HealthKitManager.shared.isAuthorized
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    // ── Quick stats row ────────────────────────────────
                    HStack(spacing: 12) {
                        QuickStatCard(
                            icon: "bolt.fill",
                            iconColor: .yellow,
                            value: "\(totalSessions)",
                            label: "Fasts (\(viewModel.selectedRange.rawValue))"
                        )
                        QuickStatCard(
                            icon: "clock.fill",
                            iconColor: .blue,
                            value: avgDuration > 0 ? avgDuration.fastDurationString() : "—",
                            label: "Avg Duration"
                        )
                    }

                    // ── Streak section ─────────────────────────────────
                    FastingStreakView(sessions: sessions)

                    // ── Duration chart ─────────────────────────────────
                    DurationChartView(
                        sessions: sessions,
                        targetDuration: targetDuration,
                        viewModel: viewModel
                    )

                    // ── Completion rate ────────────────────────────────
                    CompletionRateCard(
                        rate: completionRate,
                        completedCount: completedCount,
                        totalCount: totalSessions
                    )

                    // ── Health correlation (HealthKit only) ───────────
                    if hkAuthorized && !weightSamples.isEmpty {
                        HealthCorrelationCard(
                            data: viewModel.correlationData(
                                sessions: sessions,
                                weights: weightSamples
                            )
                        )
                    }

                    Spacer().frame(height: 24)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
            }
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
            .scrollContentBackground(.hidden)
            .background(Color.appBackground.ignoresSafeArea())
            .task {
                await loadWeightSamples()
            }
        }
    }

    // MARK: - Data loading

    private func loadWeightSamples() async {
        guard hkAuthorized else { return }
        let cutoff = Date.now.addingTimeInterval(-90 * 86400)
        let samples = await HealthKitManager.shared.fetchWeightSamples(from: cutoff, to: .now)
        weightSamples = samples
    }
}

// MARK: - Quick stat card

private struct QuickStatCard: View {
    let icon: String
    let iconColor: Color
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(iconColor)

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())

            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - Completion rate card

private struct CompletionRateCard: View {
    let rate: Double          // 0.0 – 1.0
    let completedCount: Int
    let totalCount: Int

    private var percentText: String {
        "\(Int(rate * 100))%"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Completion Rate", systemImage: "checkmark.circle.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)

            HStack(spacing: 20) {
                // Donut-style arc
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: CGFloat(rate))
                        .stroke(
                            LinearGradient(
                                colors: [.appPurple, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.6), value: rate)

                    Text(percentText)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                }
                .frame(width: 80, height: 80)

                VStack(alignment: .leading, spacing: 10) {
                    CompletionStatRow(
                        value: "\(completedCount)",
                        label: "Completed",
                        color: .green
                    )
                    CompletionStatRow(
                        value: "\(totalCount - completedCount)",
                        label: "Partial / Abandoned",
                        color: .orange
                    )
                    CompletionStatRow(
                        value: "\(totalCount)",
                        label: "Total Sessions",
                        color: .white.opacity(0.5)
                    )
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct CompletionStatRow: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.45))
        }
    }
}

// MARK: - Health correlation card

private struct HealthCorrelationCard: View {
    let data: [(date: Date, weight: Double, fasted: Bool)]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Weight vs Fasting", systemImage: "scalemass.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)

            Chart(data.indices, id: \.self) { idx in
                let point = data[idx]
                PointMark(
                    x: .value("Date", point.date),
                    y: .value("kg", point.weight)
                )
                .foregroundStyle(point.fasted ? Color.appPurple : Color.orange.opacity(0.7))
                .symbolSize(40)

                LineMark(
                    x: .value("Date", point.date),
                    y: .value("kg", point.weight)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Color.white.opacity(0.15))
                .lineStyle(StrokeStyle(lineWidth: 1.5))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .week)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .foregroundStyle(Color.white.opacity(0.4))
                        .font(.system(size: 10))
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let kg = value.as(Double.self) {
                            Text(String(format: "%.0f", kg))
                                .font(.system(size: 10))
                                .foregroundStyle(Color.white.opacity(0.4))
                        }
                    }
                }
            }
            .frame(height: 160)

            // Legend
            HStack(spacing: 16) {
                HStack(spacing: 5) {
                    Circle().fill(Color.appPurple).frame(width: 8, height: 8)
                    Text("Fasting day").font(.system(size: 11)).foregroundStyle(.white.opacity(0.45))
                }
                HStack(spacing: 5) {
                    Circle().fill(Color.orange.opacity(0.7)).frame(width: 8, height: 8)
                    Text("Non-fasting day").font(.system(size: 11)).foregroundStyle(.white.opacity(0.45))
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, UserSettings.self, configurations: config)

    let settings = UserSettings.defaultSettings()
    settings.hasCompletedOnboarding = true
    container.mainContext.insert(settings)

    for i in 0..<20 {
        if i % 5 == 4 { continue }
        let start = Date.hoursAgo(Double(i) * 26)
        let hours = Double([14, 16, 18, 16].randomElement()!)
        let session = FastingSession(
            startDate: start,
            endDate: start.addingTimeInterval(hours * 3600),
            targetDuration: 16 * 3600,
            wasCompleted: hours >= 16
        )
        container.mainContext.insert(session)
    }

    return AnalyticsView()
        .modelContainer(container)
        .preferredColorScheme(.dark)
}
