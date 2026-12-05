import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var repository: RoutineRepository
    @State private var connectionLine = "A TestFlight build can reach a computer on the same Wi-Fi."

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Server")
                        .font(.system(size: 32, weight: .semibold, design: .serif))
                        .foregroundStyle(Theme.ink)
                    Text("Leave this empty to coach from the routines shipped in the app. The API has no login, so point it at a machine you control.")
                        .font(.body)
                        .foregroundStyle(Theme.muted)

                    TextField("http://127.0.0.1:8787", text: $repository.apiBaseURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(Theme.card)
                        .foregroundStyle(Theme.ink)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel("Server URL")

                    Button("Test connection") {
                        Task {
                            connectionLine = await repository.testConnection()
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.amber)
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Text(connectionLine)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)

                    Text("On a phone, 127.0.0.1 is the phone itself. Use the computer's LAN address and start the API with HOST=0.0.0.0.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
                .padding(20)
            }
        }
        .coachScreen()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}
