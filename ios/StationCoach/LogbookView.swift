import SwiftUI
import StationCoachCore

struct LogbookView: View {
    @EnvironmentObject private var repository: RoutineRepository

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if repository.logbook.entries.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No sessions yet")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    Text("Finish a station block and it will show up here, even if the server is offline.")
                        .font(.body)
                        .foregroundStyle(Theme.muted)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(repository.logbook.entries) { entry in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(entry.routineTitle)
                                    .font(.headline)
                                    .foregroundStyle(Theme.ink)
                                Text("\(clock(entry.elapsedSeconds)) · \(entry.completedStations) stations · round \(entry.reachedRound)")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.muted)
                                Text(entry.finishedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(Theme.amber)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                    .padding(20)
                }
            }
        }
        .coachScreen()
        .navigationTitle("Logbook")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
