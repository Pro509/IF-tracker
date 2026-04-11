// StartFastSheet.swift
// IFTracker
//
// Bottom sheet presented when the user taps "Start Fast".
// Lets them back-date the start time and pick a goal duration.

import SwiftUI

struct StartFastSheet: View {

    // MARK: - Parameters

    let defaultDuration: TimeInterval
    let onStart: (Date, TimeInterval) -> Void

    // MARK: - Environment

    @Environment(\.dismiss) private var dismiss

    // MARK: - Duration option

    private struct DurationOption: Identifiable {
        let id: Int          // hours; -1 = custom
        let label: String

        static let options: [DurationOption] = [
            DurationOption(id: 14, label: "14h"),
            DurationOption(id: 16, label: "16h"),
            DurationOption(id: 18, label: "18h"),
            DurationOption(id: 20, label: "20h"),
            DurationOption(id: 24, label: "24h"),
            DurationOption(id: -1, label: "Custom")
        ]
    }

    // MARK: - State

    @State private var startTime: Date = .now
    @State private var selectedHours: Int = 16
    @State private var isCustom: Bool = false
    @State private var customHours: Int = 18

    // MARK: - Computed

    private var goalDurationSeconds: TimeInterval {
        TimeInterval(isCustom ? customHours : selectedHours) * 3600
    }

    private var endTime: Date {
        startTime.addingTimeInterval(goalDurationSeconds)
    }

    private var endTimeLabel: String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let prefix = calendar.isDateInToday(endTime) ? "Today" :
                     calendar.isDateInTomorrow(endTime) ? "Tomorrow" : endTime.relativeLabel()
        return "\(prefix), \(formatter.string(from: endTime))"
    }

    // MARK: - Appearance init

    init(defaultDuration: TimeInterval, onStart: @escaping (Date, TimeInterval) -> Void) {
        self.defaultDuration = defaultDuration
        self.onStart = onStart
        // Pre-select hours matching the default duration
        let hours = Int(defaultDuration / 3600)
        let preset = [14, 16, 18, 20, 24]
        if preset.contains(hours) {
            _selectedHours = State(initialValue: hours)
        } else {
            _isCustom = State(initialValue: true)
            _customHours = State(initialValue: max(13, min(hours, 72)))
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ── Start Time picker ──────────────────────────────
                    sectionCard {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Start Time", systemImage: "clock")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)

                            DatePicker(
                                "Start Time",
                                selection: $startTime,
                                in: Date.now.addingTimeInterval(-24 * 3600) ... Date.now,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .datePickerStyle(.compact)
                            .labelsHidden()
                        }
                    }

                    // ── Goal selector ──────────────────────────────────
                    sectionCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Fasting Goal", systemImage: "target")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)

                            // Scrollable chip row
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(DurationOption.options) { option in
                                        DurationChip(
                                            label: option.label,
                                            isSelected: option.id == -1
                                                ? isCustom
                                                : (!isCustom && selectedHours == option.id)
                                        ) {
                                            withAnimation(.spring(response: 0.3)) {
                                                if option.id == -1 {
                                                    isCustom = true
                                                } else {
                                                    isCustom = false
                                                    selectedHours = option.id
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Custom hours stepper
                            if isCustom {
                                HStack {
                                    Text("Custom hours:")
                                        .font(.system(size: 15))
                                    Spacer()
                                    Stepper("\(customHours)h", value: $customHours, in: 13...72)
                                }
                                .transition(.move(edge: .top).combined(with: .opacity))
                            }
                        }
                    }

                    // ── End time preview ───────────────────────────────
                    sectionCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Estimated end time")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                Text(endTimeLabel)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .contentTransition(.numericText())
                                    .animation(.easeInOut(duration: 0.25), value: endTimeLabel)
                            }
                            Spacer()
                            Image(systemName: "flag.checkered")
                                .font(.system(size: 28))
                                .foregroundStyle(Color.appPurple)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .navigationTitle("Start a Fast")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Pinned "Start Fast" CTA above home indicator
                Button {
                    onStart(startTime, goalDurationSeconds)
                    dismiss()
                } label: {
                    Text("Start Fast")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.appPurple)
                .controlSize(.large)
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .background(.ultraThinMaterial)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Section card builder

    @ViewBuilder
    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Duration Chip

private struct DurationChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isSelected ? .white : .white.opacity(0.65))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    isSelected
                        ? AnyShapeStyle(Color.appPurple)
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? Color.clear : Color.white.opacity(0.15),
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    Color.appBackground
        .ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            StartFastSheet(
                defaultDuration: 16 * 3600,
                onStart: { _, _ in }
            )
        }
        .preferredColorScheme(.dark)
}
