// FastingStreakView.swift
// IFTracker
//
// Glass card showing current streak, longest streak, and a 5-week calendar grid.

import SwiftUI
import SwiftData

struct FastingStreakView: View {

    // MARK: - Parameters

    let sessions: [FastingSession]

    // MARK: - View model (stateless, pure helpers)

    private let historyVM = HistoryViewModel()

    // MARK: - Computed

    private var currentStreak: Int {
        historyVM.currentStreak(from: sessions)
    }

    private var longestStreak: Int {
        historyVM.longestStreak(from: sessions)
    }

    // MARK: - Calendar grid data

    /// Returns the 35 calendar days (5 weeks) ending today (last column = today).
    private var calendarDays: [CalendarDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        // Build a map of completed/partial days
        var completedDays = Set<Date>()
        var partialDays   = Set<Date>()

        for session in sessions {
            guard session.endDate != nil else { continue }
            let day = calendar.startOfDay(for: session.startDate)
            if session.wasCompleted {
                completedDays.insert(day)
            } else {
                if !completedDays.contains(day) {
                    partialDays.insert(day)
                }
            }
        }

        var days: [CalendarDay] = []
        for offset in stride(from: -34, through: 0, by: 1) {
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let isFuture = date > today
            let status: DayStatus
            if isFuture {
                status = .future
            } else if completedDays.contains(date) {
                status = .completed
            } else if partialDays.contains(date) {
                status = .partial
            } else {
                status = .none
            }
            days.append(CalendarDay(date: date, status: status))
        }
        return days
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {

            // Header
            Label("Fasting Streak", systemImage: "flame.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)

            // Streak numbers
            HStack(spacing: 0) {
                StreakStatView(
                    value: currentStreak,
                    label: "Day Streak",
                    icon: "flame.fill",
                    iconColor: currentStreak > 0 ? .orange : .white.opacity(0.3)
                )

                Divider()
                    .background(Color.white.opacity(0.12))
                    .frame(height: 56)
                    .padding(.horizontal, 20)

                StreakStatView(
                    value: longestStreak,
                    label: "Longest",
                    icon: "trophy.fill",
                    iconColor: .yellow
                )
            }

            // Calendar grid
            VStack(spacing: 5) {

                // Day-of-week headers
                HStack(spacing: 0) {
                    ForEach(["M", "T", "W", "T", "F", "S", "S"], id: \.self) { label in
                        Text(label)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.35))
                            .frame(maxWidth: .infinity)
                    }
                }

                // 5 rows of 7 days
                let columns = calendarDays.chunked(into: 7)
                ForEach(columns.indices, id: \.self) { rowIndex in
                    HStack(spacing: 0) {
                        ForEach(columns[rowIndex]) { day in
                            CalendarDotView(day: day)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }

            // Legend
            HStack(spacing: 16) {
                CalendarLegendItem(color: .green,   label: "Completed")
                CalendarLegendItem(color: .orange,  label: "Partial")
                CalendarLegendItem(color: .white.opacity(0.12), label: "None")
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

// MARK: - Calendar Day Model

private enum DayStatus {
    case completed, partial, none, future
}

private struct CalendarDay: Identifiable {
    let id = UUID()
    let date: Date
    let status: DayStatus
}

// MARK: - Calendar Dot

private struct CalendarDotView: View {
    let day: CalendarDay

    private var fillColor: Color {
        switch day.status {
        case .completed: return .green
        case .partial:   return .orange
        case .none:      return .white.opacity(0.08)
        case .future:    return .clear
        }
    }

    private var strokeColor: Color {
        switch day.status {
        case .future:    return Color.white.opacity(0.08)
        default:         return Color.clear
        }
    }

    var body: some View {
        Circle()
            .fill(fillColor)
            .overlay(Circle().stroke(strokeColor, lineWidth: 1))
            .frame(width: 22, height: 22)
            .padding(.vertical, 3)
    }
}

// MARK: - Streak Stat

private struct StreakStatView: View {
    let value: Int
    let label: String
    let icon: String
    let iconColor: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(iconColor)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(value)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
    }
}

// MARK: - Legend item

private struct CalendarLegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
        }
    }
}

// MARK: - Array chunked helper

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, configurations: config)

    for i in 0..<21 {
        if i % 4 == 3 { continue }  // Skip some days for variety
        let start = Date.hoursAgo(Double(i) * 26)
        let session = FastingSession(
            startDate: start,
            endDate: start.addingTimeInterval(16 * 3600),
            targetDuration: 16 * 3600,
            wasCompleted: i % 5 != 0
        )
        container.mainContext.insert(session)
    }

    let sessions = (try? container.mainContext.fetch(FetchDescriptor<FastingSession>())) ?? []

    return ZStack {
        Color.appBackground.ignoresSafeArea()
        FastingStreakView(sessions: sessions)
            .padding(20)
    }
    .preferredColorScheme(.dark)
}
