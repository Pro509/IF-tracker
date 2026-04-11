// HomeView.swift
// IFTracker
//
// The primary timer screen. Renders an idle state when no fast is running
// and a live tracking state when a fast is active.

import SwiftUI
import SwiftData

struct HomeView: View {

    // MARK: - Environment & queries

    @Environment(\.modelContext) private var modelContext
    @Environment(TimerViewModel.self) private var timerVM
    @Query(sort: \FastingSession.startDate, order: .reverse) private var sessions: [FastingSession]
    @Query private var allSettings: [UserSettings]

    // MARK: - Sheet state

    @State private var showStartSheet: Bool = false
    @State private var showControlsSheet: Bool = false

    // MARK: - Computed helpers

    private var settings: UserSettings? { allSettings.first }
    private var defaultDuration: TimeInterval { settings?.defaultTargetDuration ?? 16 * 3600 }

    private var lastCompletedSession: FastingSession? {
        sessions.first(where: { $0.endDate != nil })
    }

    private var lastFastSummary: String {
        guard let last = lastCompletedSession else { return "No fasts recorded yet" }
        let durationStr = last.duration.fastDurationString()
        let ago = relativeTimeAgo(from: last.startDate)
        return "Last fast: \(durationStr) · \(ago)"
    }

    // MARK: - Animated gradient background

    @State private var animateGradient: Bool = false

    private var backgroundColors: [Color] {
        if timerVM.activeSession != nil {
            return [
                Color.stageColor(for: timerVM.currentStage).opacity(0.45),
                Color.stageColorSecondary(for: timerVM.currentStage).opacity(0.25),
                Color.appBackground
            ]
        } else {
            return [
                Color(red: 0.1, green: 0.15, blue: 0.35).opacity(0.8),
                Color(red: 0.06, green: 0.06, blue: 0.14),
                Color.appBackground
            ]
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                // Animated background
                LinearGradient(
                    colors: backgroundColors,
                    startPoint: animateGradient ? .topLeading : .topTrailing,
                    endPoint: animateGradient ? .bottomTrailing : .bottomLeading
                )
                .ignoresSafeArea()
                .animation(
                    .easeInOut(duration: 3.0).repeatForever(autoreverses: true),
                    value: animateGradient
                )
                .animation(.easeInOut(duration: 0.8), value: timerVM.activeSession?.id)

                // Content
                if timerVM.activeSession != nil {
                    activeView
                } else {
                    idleView
                }
            }
            .navigationTitle(timerVM.activeSession != nil ? "Fasting…" : "IF Tracker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if timerVM.activeSession != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Stop") {
                            showControlsSheet = true
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.red)
                    }
                }
            }
            .sheet(isPresented: $showStartSheet) {
                StartFastSheet(defaultDuration: defaultDuration) { startDate, duration in
                    timerVM.startFast(
                        startDate: startDate,
                        targetDuration: duration,
                        context: modelContext
                    )
                }
            }
            .sheet(isPresented: $showControlsSheet) {
                ActiveFastControlsView(
                    onEnd: {
                        await timerVM.endFast(context: modelContext)
                    },
                    onCancel: {
                        timerVM.cancelFast(context: modelContext)
                    },
                    onKeepGoing: {}
                )
            }
        }
        .onAppear {
            animateGradient = true
        }
    }

    // MARK: - Idle state

    private var idleView: some View {
        VStack(spacing: 0) {
            Spacer()

            // Large idle ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 3)
                    .frame(width: 260, height: 260)

                Circle()
                    .stroke(
                        style: StrokeStyle(
                            lineWidth: 14,
                            dash: [8, 12]
                        )
                    )
                    .frame(width: 246, height: 246)
                    .foregroundStyle(Color.white.opacity(0.08))

                VStack(spacing: 8) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(Color(red: 0.5, green: 0.6, blue: 1.0))

                    Text("Start Your Fast")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }

            Spacer().frame(height: 28)

            // Last fast summary
            Text(lastFastSummary)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .padding(.horizontal, 24)

            Spacer()

            // Start button
            Button {
                showStartSheet = true
            } label: {
                Label("Start Fast", systemImage: "play.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.appPurple)
            .controlSize(.large)
            .padding(.horizontal, 28)
            .padding(.bottom, 48)
        }
    }

    // MARK: - Active state

    private var activeView: some View {
        VStack(spacing: 0) {
            Spacer()

            // Timer ring
            TimerRingView(
                progress: timerVM.progressFraction,
                stage: timerVM.currentStage,
                elapsedString: timerVM.formattedElapsed,
                diameter: 264
            )

            Spacer().frame(height: 32)

            // Stage card
            StageCardView(
                stage: timerVM.currentStage,
                nextStageIn: nextStageInString()
            )
            .padding(.horizontal, 24)

            Spacer().frame(height: 16)

            // Start / goal labels
            if let session = timerVM.activeSession {
                VStack(spacing: 6) {
                    fastTimeLabel(
                        prefix: "Started:",
                        date: session.startDate,
                        icon: "play.circle"
                    )
                    fastTimeLabel(
                        prefix: "Goal:",
                        date: session.startDate.addingTimeInterval(session.targetDuration),
                        icon: "flag.circle"
                    )
                }
                .padding(.horizontal, 28)
            }

            Spacer()
        }
    }

    // MARK: - Helpers

    private func nextStageInString() -> String? {
        guard let hours = timerVM.hoursUntilNextStage else { return nil }
        let totalMinutes = Int(hours * 60)
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        if h > 0 {
            return "\(h)h \(m)m"
        } else {
            return "\(m)m"
        }
    }

    private func fastTimeLabel(prefix: String, date: Date, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.4))
            Text(prefix)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
            Text("\(date.relativeLabel()), \(date.timeLabel())")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
        }
    }

    private func relativeTimeAgo(from date: Date) -> String {
        let seconds = Date.now.timeIntervalSince(date)
        let days = Int(seconds / 86400)
        if days == 0 { return "today" }
        if days == 1 { return "yesterday" }
        return "\(days) days ago"
    }
}

// MARK: - Preview

#Preview("Idle") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, UserSettings.self, configurations: config)
    let settings = UserSettings.defaultSettings()
    settings.hasCompletedOnboarding = true
    container.mainContext.insert(settings)

    return HomeView()
        .modelContainer(container)
        .environment(TimerViewModel())
        .preferredColorScheme(.dark)
}

#Preview("Active") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, UserSettings.self, configurations: config)

    let session = FastingSession(startDate: .hoursAgo(10.5), targetDuration: 16 * 3600)
    container.mainContext.insert(session)

    let vm = TimerViewModel()
    vm.loadActiveSession(context: container.mainContext)

    return HomeView()
        .modelContainer(container)
        .environment(vm)
        .preferredColorScheme(.dark)
}
