// DurationChartView.swift
// IFTracker
//
// Glass-card bar chart showing fasting duration per day for the selected time range.

import SwiftUI
import SwiftData
import Charts

struct DurationChartView: View {

    // MARK: - Parameters

    let sessions: [FastingSession]
    let targetDuration: TimeInterval   // seconds (the user's default goal)
    @Bindable var viewModel: AnalyticsViewModel

    // MARK: - Computed

    private var data: [AnalyticsViewModel.DurationDataPoint] {
        viewModel.durationData(from: sessions)
    }

    private var targetHours: Double {
        targetDuration / 3600
    }

    private var hasAnyData: Bool {
        data.contains { $0.hours > 0 }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            // Header row
            HStack {
                Label("Duration", systemImage: "chart.bar.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)

                Spacer()

                // Range picker
                Picker("Range", selection: $viewModel.selectedRange) {
                    ForEach(AnalyticsViewModel.TimeRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 160)
            }

            if hasAnyData {
                chartView
            } else {
                noDataView
            }
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Chart

    private var chartView: some View {
        Chart {
            // Bars
            ForEach(data) { point in
                BarMark(
                    x: .value("Date", point.date, unit: .day),
                    y: .value("Hours", point.hours)
                )
                .foregroundStyle(
                    point.completed
                        ? AnyShapeStyle(Color.appPurple.gradient)
                        : AnyShapeStyle(Color.orange.opacity(0.7).gradient)
                )
                .cornerRadius(4)
            }

            // Target line
            RuleMark(y: .value("Target", targetHours))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                .foregroundStyle(Color.white.opacity(0.35))
                .annotation(position: .overlay, alignment: .center) {
                    Text("\(Int(targetHours))h goal")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.ultraThinMaterial, in: Capsule())
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: strideCount)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.white.opacity(0.06))
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .foregroundStyle(Color.white.opacity(0.45))
                    .font(.system(size: 10))
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.white.opacity(0.06))
                AxisValueLabel {
                    if let hours = value.as(Double.self) {
                        Text("\(Int(hours))h")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.white.opacity(0.45))
                    }
                }
            }
        }
        .chartYScale(domain: 0 ... max(targetHours * 1.2, data.map(\.hours).max().map { $0 * 1.15 } ?? 24))
        .frame(height: 180)
        .animation(.easeInOut(duration: 0.4), value: viewModel.selectedRange)

        // Legend
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 16) {
                LegendDot(color: .appPurple,       label: "Completed")
                LegendDot(color: .orange.opacity(0.7), label: "Partial")
                LegendDot(color: .white.opacity(0.35), label: "Goal line", isDashed: true)
            }
            .padding(.top, 8)
        }
    }

    // MARK: - Empty state

    private var noDataView: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.bar")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.2))
            Text("No fasts yet")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.35))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
    }

    // MARK: - Helpers

    private var strideCount: Int {
        switch viewModel.selectedRange {
        case .week:    return 1
        case .month:   return 5
        case .quarter: return 14
        }
    }
}

// MARK: - Legend Dot

private struct LegendDot: View {
    let color: Color
    let label: String
    var isDashed: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            if isDashed {
                Rectangle()
                    .fill(color)
                    .frame(width: 12, height: 2)
                    .overlay(
                        Rectangle()
                            .fill(Color.clear)
                            .frame(width: 12, height: 2)
                            .background(
                                LinearGradient(
                                    colors: [color, color, Color.clear, Color.clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
            } else {
                RoundedRectangle(cornerRadius: 3)
                    .fill(color)
                    .frame(width: 12, height: 10)
            }
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
        }
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, configurations: config)

    for i in 0..<14 {
        let start = Date.hoursAgo(Double(i) * 26)
        let hours = Double([14, 16, 18, 13, 16, 0, 16].randomElement()!)
        if hours > 0 {
            let session = FastingSession(
                startDate: start,
                endDate: start.addingTimeInterval(hours * 3600),
                targetDuration: 16 * 3600,
                wasCompleted: hours >= 16
            )
            container.mainContext.insert(session)
        }
    }
    try! container.mainContext.save()

    let sessions = (try? container.mainContext.fetch(FetchDescriptor<FastingSession>())) ?? []
    let vm = AnalyticsViewModel()

    return ZStack {
        Color.appBackground.ignoresSafeArea()
        DurationChartView(sessions: sessions, targetDuration: 16 * 3600, viewModel: vm)
            .padding(20)
    }
    .preferredColorScheme(.dark)
}
