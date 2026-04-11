// ActiveFastControlsView.swift
// IFTracker
//
// Sheet shown when the user taps "Stop" during an active fast.
// Presents three options: End Fast, Cancel Fast, or Keep Going.

import SwiftUI

struct ActiveFastControlsView: View {

    // MARK: - Parameters

    let onEnd: () async -> Void
    let onCancel: () -> Void
    let onKeepGoing: () -> Void

    // MARK: - State

    @State private var showCancelConfirm: Bool = false
    @State private var isEnding: Bool = false
    @Environment(\.dismiss) private var dismiss

    // MARK: - Body

    var body: some View {
        VStack(spacing: 14) {

            // Pull-down indicator
            Capsule()
                .fill(Color.white.opacity(0.3))
                .frame(width: 40, height: 4)
                .padding(.top, 8)

            Text("What would you like to do?")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .padding(.top, 4)
                .padding(.bottom, 4)

            // ── End Fast ───────────────────────────────────────────────
            ControlCard(
                icon: "checkmark.circle.fill",
                iconColor: .green,
                title: "End Fast",
                subtitle: "Save this session to your history"
            ) {
                Task {
                    isEnding = true
                    await onEnd()
                    isEnding = false
                    dismiss()
                }
            }
            .overlay(alignment: .trailing) {
                if isEnding {
                    ProgressView()
                        .tint(.white)
                        .padding(.trailing, 20)
                }
            }
            .disabled(isEnding)

            // ── Cancel Fast ────────────────────────────────────────────
            ControlCard(
                icon: "trash.fill",
                iconColor: .red,
                title: "Cancel Fast",
                subtitle: "Delete this session with no record"
            ) {
                showCancelConfirm = true
            }
            .confirmationDialog(
                "Cancel this fast?",
                isPresented: $showCancelConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete Fast", role: .destructive) {
                    onCancel()
                    dismiss()
                }
                Button("Keep Going", role: .cancel) {}
            } message: {
                Text("This session will be permanently deleted from your history.")
            }

            // ── Keep Going ─────────────────────────────────────────────
            ControlCard(
                icon: "arrow.forward.circle.fill",
                iconColor: .blue,
                title: "Keep Going",
                subtitle: "Continue your fast"
            ) {
                onKeepGoing()
                dismiss()
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .presentationDetents([.fraction(0.45)])
        .presentationDragIndicator(.hidden)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Control Card

private struct ControlCard: View {

    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Icon
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: 44, height: 44)

                // Labels
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.25))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(iconColor.opacity(0.18), lineWidth: 1)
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
            ActiveFastControlsView(
                onEnd: {},
                onCancel: {},
                onKeepGoing: {}
            )
        }
        .preferredColorScheme(.dark)
}
