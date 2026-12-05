import Foundation
import StationCoachCore

enum SyncResult {
    case localOnly
    case synced
    case failed
    case invalidURL
}

@MainActor
final class RoutineRepository: ObservableObject {
    @Published private(set) var routines: [Routine]
    @Published private(set) var logbook: Logbook
    @Published var banner: String?
    @Published var apiBaseURL: String {
        didSet { defaults.set(apiBaseURL, forKey: Keys.apiBaseURL) }
    }

    private let defaults: UserDefaults

    init(routines: [Routine]? = nil, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let routines {
            self.routines = routines
            self.banner = nil
        } else if
            let url = Bundle.main.url(forResource: "routines", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let loaded = try? Catalog.load(from: data)
        {
            self.routines = loaded
            self.banner = loaded.isEmpty ? "The built-in routines could not be read." : nil
        } else {
            self.routines = []
            self.banner = "The built-in routines could not be read."
        }

        if let data = defaults.data(forKey: Keys.logbook), let loaded = try? Logbook.load(from: data) {
            self.logbook = loaded
        } else {
            self.logbook = Logbook()
        }
        self.apiBaseURL = defaults.string(forKey: Keys.apiBaseURL) ?? ""
    }

    func refreshFromServer() async {
        let trimmed = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let client = makeClient() else {
            banner = "The server URL needs http:// or https://."
            return
        }
        do {
            let remote = try await client.routines()
            let data = try JSONEncoder().encode(remote)
            let loaded = try Catalog.load(from: data)
            routines = loaded
            banner = nil
        } catch {
            if !routines.isEmpty {
                banner = "Couldn't reach the server. Showing routines saved in the app."
            }
        }
    }

    func testConnection() async -> String {
        guard let client = makeClient() else {
            let trimmed = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return "No server URL. The app will keep using its built-in routines."
            }
            return "Use a full URL, including http:// or https://."
        }
        do {
            try await client.health()
            return "The server answered."
        } catch {
            return "The server did not answer."
        }
    }

    func sync(_ log: SessionLog) async -> SyncResult {
        record(log)
        let trimmed = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .localOnly }
        guard let client = makeClient() else { return .invalidURL }
        do {
            try await client.submit(log)
            return .synced
        } catch {
            return .failed
        }
    }

    private func record(_ log: SessionLog) {
        logbook.record(log)
        if let data = try? logbook.jsonData() {
            defaults.set(data, forKey: Keys.logbook)
        }
    }

    private func makeClient() -> APIClient? {
        let trimmed = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased() else { return nil }
        guard scheme == "http" || scheme == "https", url.host != nil else { return nil }
        return APIClient(baseURL: url)
    }

    private enum Keys {
        static let apiBaseURL = "stationcoach.apiBaseURL"
        static let logbook = "stationcoach.logbook"
    }
}
