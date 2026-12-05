import SwiftUI
import StationCoachCore

struct SessionScreen: View {
    @ObservedObject var controller: SessionController
    @EnvironmentObject private var repository: RoutineRepository
    @Environment(\.dismiss) private var dismiss

    @State private var syncLine = "Work the station in front of you."
    @State private var didSave = false
    @State private var confirmEnd = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 20) {
                if controller.engine.phase == .finished {
                    summary
                } else {
                    liveSession
                }
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
        .onAppear { controller.start() }
        .onChange(of: controller.engine.phase) { _, phase in
            guard phase == .finished else { return }
            Task { await save() }
        }
        .confirmationDialog("End this session?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End and save", role: .destructive) {
                controller.end()
            }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("Stations you have not finished stay unfinished.")
        }
    }

    private var liveSession: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(phaseLabel)
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(phaseColor)
                Spacer()
                Button("End") { confirmEnd = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.muted)
            }

            Text(controller.engine.remainingClock)
                .font(.system(size: 88, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .foregroundStyle(Theme.ink)
                .accessibilityLabel("\(controller.engine.remainingSeconds) seconds remaining")

            Text(headline)
                .font(.system(size: 32, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text(detail)
                .font(.body)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            Text(progressLine)
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.ink.opacity(0.85))

            Spacer(minLength: 12)

            HStack(spacing: 12) {
                Button(controller.engine.isPaused ? "Resume" : "Pause") {
                    controller.togglePause()
                }
                .buttonStyle(CoachButtonStyle(filled: true))

                Button(controller.engine.phase == .rest ? "Skip rest" : "Skip station") {
                    controller.skip()
                }
                .buttonStyle(CoachButtonStyle(filled: false))
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Session complete")
                .font(.caption.weight(.bold))
                .tracking(1.4)
                .foregroundStyle(Theme.amber)
            Text(controller.engine.routine.title)
                .font(.system(size: 34, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.ink)
            Text(controller.engine.elapsedClock)
                .font(.system(size: 64, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
                .accessibilityLabel("\(controller.engine.elapsedSeconds) seconds trained")
            Text("\(controller.engine.completedStations) stations finished · round \(controller.engine.round)")
                .font(.body)
                .foregroundStyle(Theme.muted)
            Text(syncLine)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(CoachButtonStyle(filled: true))
        }
    }

    private var phaseLabel: String {
        switch controller.engine.phase {
        case .work: return "WORK"
        case .rest: return "REST"
        case .finished: return "DONE"
        }
    }

    private var phaseColor: Color {
        controller.engine.phase == .rest ? Theme.rest : Theme.amber
    }

    private var headline: String {
        switch controller.engine.phase {
        case .work:
            return controller.engine.currentStation?.name ?? "Station"
        case .rest:
            return "Rest"
        case .finished:
            return "Done"
        }
    }

    private var detail: String {
        switch controller.engine.phase {
        case .work:
            return controller.engine.currentStation?.cue ?? ""
        case .rest:
            return "Next: \(controller.engine.upcoming)"
        case .finished:
            return "Saved."
        }
    }

    private var progressLine: String {
        let stationCount = controller.engine.routine.stations.count
        let stationNumber = min(controller.engine.stationIndex + 1, stationCount)
        return "Round \(controller.engine.round) of \(controller.engine.routine.rounds) · station \(stationNumber) of \(stationCount)"
    }

    private func save() async {
        guard !didSave else { return }
        didSave = true
        guard controller.engine.elapsedSeconds > 0 || controller.engine.completedStations > 0 else {
            syncLine = "Nothing to save."
            return
        }
        guard let log = controller.makeLog() else {
            syncLine = "This session could not be saved."
            return
        }
        switch await repository.sync(log) {
        case .localOnly:
            syncLine = "Saved on this iPhone."
        case .synced:
            syncLine = "Saved on this iPhone and sent to the server."
        case .failed:
            syncLine = "Saved on this iPhone. The server didn't take the log."
        case .invalidURL:
            syncLine = "Saved on this iPhone. The server URL needs http:// or https://."
        }
    }
}

private struct CoachButtonStyle: ButtonStyle {
    var filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(filled ? Theme.amber : Theme.card)
            .foregroundStyle(filled ? Color.black : Theme.ink)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
