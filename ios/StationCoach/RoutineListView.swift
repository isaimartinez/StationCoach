import SwiftUI
import StationCoachCore

struct RoutineListView: View {
    @EnvironmentObject private var repository: RoutineRepository

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("StationCoach")
                            .font(.system(size: 36, weight: .semibold, design: .serif))
                            .foregroundStyle(Theme.ink)
                        Text("Run a circuit one station at a time.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                    }

                    if let banner = repository.banner {
                        Text(banner)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    if repository.routines.isEmpty {
                        Text("No routines yet. The catalog in the app bundle did not load.")
                            .font(.body)
                            .foregroundStyle(Theme.muted)
                    } else {
                        ForEach(repository.routines) { routine in
                            NavigationLink(value: routine) {
                                RoutineCard(routine: routine)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
        }
        .coachScreen()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Routine.self) { routine in
            RoutineDetailView(routine: routine)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink("Logbook") {
                    LogbookView()
                }
                .foregroundStyle(Theme.amber)
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                        .foregroundStyle(Theme.ink)
                }
                .accessibilityLabel("Settings")
            }
        }
        .task {
            await repository.refreshFromServer()
        }
    }
}

#Preview {
    NavigationStack {
        RoutineListView()
    }
    .environmentObject(
        RoutineRepository(
            routines: [
                Routine(
                    id: "preview",
                    title: "Morning Reset",
                    summary: "Four easy stations to wake the hips, the upper back, and the breath.",
                    rounds: 3,
                    stations: [
                        Station(id: "hips", name: "Hip openers", cue: "Slow circles. Keep the chest tall.", workSeconds: 40, restSeconds: 15)
                    ]
                )
            ],
            defaults: UserDefaults(suiteName: "StationCoachPreview") ?? .standard
        )
    )
    .preferredColorScheme(.dark)
}

private struct RoutineCard: View {
    let routine: Routine

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(routine.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)
            Text(routine.summary)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(routine.stations.count) stations · \(routine.rounds) rounds · \(routine.plannedMinutesRounded) min")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.amber)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}
