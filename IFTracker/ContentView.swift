// ContentView.swift
// IFTracker
//
// Root 4-tab container using the iOS 26 Tab API with a Liquid Glass floating tab bar.

import SwiftUI

struct ContentView: View {

    @State private var timerViewModel = TimerViewModel()
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView {
            Tab("Timer", systemImage: "timer") {
                HomeView()
                    .environment(timerViewModel)
            }
            Tab("History", systemImage: "list.bullet") {
                HistoryView()
            }
            Tab("Analytics", systemImage: "chart.bar.fill") {
                AnalyticsView()
            }
            Tab("Settings", systemImage: "gearshape.fill") {
                SettingsView()
            }
        }
        .tint(.appPurple)
        .onAppear {
            timerViewModel.loadActiveSession(context: modelContext)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [FastingSession.self, UserSettings.self], inMemory: true)
}
