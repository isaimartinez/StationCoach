import Foundation

/// One timed block inside a circuit.
public struct Station: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var cue: String
    public var workSeconds: Int
    public var restSeconds: Int

    public init(id: String, name: String, cue: String, workSeconds: Int, restSeconds: Int) {
        self.id = id
        self.name = name
        self.cue = cue
        self.workSeconds = workSeconds
        self.restSeconds = restSeconds
    }
}

/// A circuit the coach can run. Rest after the final station of the final round is not coached.
public struct Routine: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var title: String
    public var summary: String
    public var rounds: Int
    public var stations: [Station]

    public init(id: String, title: String, summary: String, rounds: Int, stations: [Station]) {
        self.id = id
        self.title = title
        self.summary = summary
        self.rounds = rounds
        self.stations = stations
    }

    /// Seconds the engine will actually count. The rest written on the last station is skipped once, at the end.
    public var plannedSeconds: Int {
        guard !stations.isEmpty, rounds >= 1 else { return 0 }
        let perRound = stations.reduce(0) { $0 + $1.workSeconds + $1.restSeconds }
        return perRound * rounds - stations[stations.count - 1].restSeconds
    }

    public var plannedMinutesRounded: Int {
        max(1, Int((Double(plannedSeconds) / 60.0).rounded()))
    }

    public var plannedLengthLabel: String {
        let minutes = plannedSeconds / 60
        let seconds = plannedSeconds % 60
        if seconds == 0 {
            return "\(minutes) min"
        }
        return "\(minutes) min \(seconds) sec"
    }
}
