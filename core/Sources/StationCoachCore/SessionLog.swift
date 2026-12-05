import Foundation

public struct SessionLog: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var routineId: String
    public var routineTitle: String
    public var startedAt: Date
    public var finishedAt: Date
    public var elapsedSeconds: Int
    public var completedStations: Int
    public var reachedRound: Int

    public init(
        id: String,
        routineId: String,
        routineTitle: String,
        startedAt: Date,
        finishedAt: Date,
        elapsedSeconds: Int,
        completedStations: Int,
        reachedRound: Int
    ) {
        self.id = id
        self.routineId = routineId
        self.routineTitle = routineTitle
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.elapsedSeconds = elapsedSeconds
        self.completedStations = completedStations
        self.reachedRound = reachedRound
    }
}

public struct Logbook: Equatable, Sendable {
    public private(set) var entries: [SessionLog]

    public init(entries: [SessionLog] = []) {
        self.entries = entries.sorted { $0.finishedAt > $1.finishedAt }
    }

    /// Inserts a log at the front. A second save with the same id replaces the older one.
    public mutating func record(_ log: SessionLog) {
        entries.removeAll { $0.id == log.id }
        entries.append(log)
        entries.sort { $0.finishedAt > $1.finishedAt }
    }

    public func jsonData() throws -> Data {
        try StationJSON.encoder().encode(entries)
    }

    public static func load(from data: Data) throws -> Logbook {
        let decoded = try StationJSON.decoder().decode([SessionLog].self, from: data)
        return Logbook(entries: decoded)
    }
}

public enum StationJSON {
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
