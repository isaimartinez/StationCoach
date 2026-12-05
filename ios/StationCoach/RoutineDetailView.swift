import SwiftUI
import StationCoachCore

struct RoutineDetailView: View {
    let routine: Routine
    @State private var session: SessionController?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(routine.title)
                            .font(.system(size: 32, weight: .semibold, design: .serif))
                            .foregroundStyle(Theme.ink)
                        Text(routine.summary)
                            .font(.body)
                            .foregroundStyle(Theme.muted)
                        Text(routine.plannedLengthLabel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.amber)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Stations")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        ForEach(Array(routine.stations.enumerated()), id: \.element.id) { index, station in
                            StationRow(index: index + 1, station: station)
                        }
                    }

                    Button {
                        session = SessionController(routine: routine)
                    } label: {
                        Text("Start session")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Theme.amber)
                            .foregroundStyle(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(SessionController(routine: routine) == nil)
                    .accessibilityHint("Opens the station clock")
                }
                .padding(20)
            }
        }
        .coachScreen()
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $session) { controller in
            SessionScreen(controller: controller)
        }
    }
}

private struct StationRow: View {
    let index: Int
    let station: Station

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(String(format: "%02d", index))
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(.black)
                .frame(width: 36, height: 36)
                .background(Theme.amber)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(station.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(station.cue)
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(station.workSeconds)s work · \(station.restSeconds)s rest")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.ink.opacity(0.8))
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
