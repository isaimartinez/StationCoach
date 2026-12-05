import SwiftUI

@main
struct StationCoachApp: App {
    @StateObject private var repository = RoutineRepository()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                RoutineListView()
            }
            .environmentObject(repository)
            .tint(Theme.amber)
            .preferredColorScheme(.dark)
        }
    }
}
