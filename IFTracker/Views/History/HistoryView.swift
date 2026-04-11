// HistoryView.swift
// IFTracker
//
// Shows a reverse-chronological list of all fasting sessions, grouped by week/month.

import SwiftUI
import SwiftData

struct HistoryView: View {

    // MARK: - Queries & environment

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FastingSession.startDate, order: .reverse) private var sessions: [FastingSession]

    // MARK: - View model

    @State private var viewModel = HistoryViewModel()

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    emptyState
                } else {
                    sessionList
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Session list

    private var sessionList: some View {
        let groups = viewModel.groupedSessions(sessions)
        return List {
            ForEach(groups, id: \.label) { group in
                Section(header: Text(group.label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .textCase(nil)
                ) {
                    ForEach(group.sessions) { session in
                        NavigationLink(value: session) {
                            HistoryRowView(session: session)
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        .listRowSeparator(.hidden)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                viewModel.delete(session: session, context: modelContext)
                            } label: {
                                Label("Delete", systemImage: "trash.fill")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .navigationDestination(for: FastingSession.self) { session in
            SessionDetailView(session: session)
        }
        .scrollContentBackground(.hidden)
        .background(Color.appBackground.ignoresSafeArea())
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 20) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(Color.appPurple.opacity(0.7))

                VStack(spacing: 8) {
                    Text("No fasts recorded yet")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Start your first fast on the Timer tab to see your history here.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
            }
            .padding(32)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 40)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color.appBackground.ignoresSafeArea())
    }
}

// MARK: - Preview

#Preview("With Data") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: FastingSession.self, UserSettings.self, configurations: config)

    // Seed sample sessions
    for i in 0..<8 {
        let start = Date.hoursAgo(Double(i) * 26 + 18)
        let duration: TimeInterval = Double([14, 16, 18, 16].randomElement()!) * 3600
        let session = FastingSession(
            startDate: start,
            endDate: start.addingTimeInterval(duration),
            targetDuration: 16 * 3600,
            wasCompleted: i % 3 != 0
        )
        container.mainContext.insert(session)
    }

    return HistoryView()
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

#Preview("Empty") {
    HistoryView()
        .modelContainer(for: FastingSession.self, inMemory: true)
        .preferredColorScheme(.dark)
}
