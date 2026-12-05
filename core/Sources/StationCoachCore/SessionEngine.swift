import Foundation

/// Counts a routine one second at a time. Paused time is not part of `elapsedSeconds`.
public struct SessionEngine: Equatable, Sendable {
    public enum Phase: String, Equatable, Sendable {
        case work
        case rest
        case finished
    }

    public let routine: Routine
    public private(set) var round: Int
    public private(set) var stationIndex: Int
    public private(set) var phase: Phase
    public private(set) var remainingSeconds: Int
    public private(set) var elapsedSeconds: Int
    public private(set) var isPaused: Bool
    public private(set) var completedStations: Int

    public init?(routine: Routine) {
        guard routine.rounds >= 1, !routine.stations.isEmpty else { return nil }
        guard routine.stations.allSatisfy({ $0.workSeconds > 0 && $0.restSeconds >= 0 }) else { return nil }
        let ids = routine.stations.map(\.id)
        guard Set(ids).count == ids.count else { return nil }

        self.routine = routine
        self.round = 1
        self.stationIndex = 0
        self.phase = .work
        self.remainingSeconds = routine.stations[0].workSeconds
        self.elapsedSeconds = 0
        self.isPaused = false
        self.completedStations = 0
    }

    public var currentStation: Station? {
        guard phase != .finished, routine.stations.indices.contains(stationIndex) else { return nil }
        return routine.stations[stationIndex]
    }

    public var remainingClock: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    public var elapsedClock: String {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// What comes after the phase on screen. Copy is part of the coaching contract.
    public var upcoming: String {
        switch phase {
        case .finished:
            return "Done"
        case .rest:
            return nextStationName ?? "Next station"
        case .work:
            if !hasAnotherWorkPhase {
                return "Finish"
            }
            if routine.stations[stationIndex].restSeconds > 0 {
                return "Rest"
            }
            return nextStationName ?? "Next station"
        }
    }

    public mutating func togglePause() {
        guard phase != .finished else { return }
        isPaused.toggle()
    }

    public mutating func tick() {
        guard !isPaused, phase != .finished else { return }
        elapsedSeconds += 1
        if remainingSeconds > 1 {
            remainingSeconds -= 1
            return
        }
        switch phase {
        case .work:
            completeWork()
        case .rest:
            moveToNextWork()
        case .finished:
            break
        }
    }

    public mutating func skip() {
        switch phase {
        case .finished:
            return
        case .work:
            completeWork()
        case .rest:
            moveToNextWork()
        }
    }

    /// Stops the session where it is. Stations that were not finished stay unfinished.
    public mutating func end() {
        guard phase != .finished else { return }
        phase = .finished
        remainingSeconds = 0
        isPaused = false
    }

    public func makeLog(id: String, startedAt: Date, finishedAt: Date) -> SessionLog? {
        guard phase == .finished, !id.isEmpty, finishedAt >= startedAt else { return nil }
        return SessionLog(
            id: id,
            routineId: routine.id,
            routineTitle: routine.title,
            startedAt: startedAt,
            finishedAt: finishedAt,
            elapsedSeconds: elapsedSeconds,
            completedStations: completedStations,
            reachedRound: round
        )
    }

    private var hasAnotherWorkPhase: Bool {
        stationIndex + 1 < routine.stations.count || round < routine.rounds
    }

    private var nextStationName: String? {
        if stationIndex + 1 < routine.stations.count {
            return routine.stations[stationIndex + 1].name
        }
        if round < routine.rounds {
            return routine.stations[0].name
        }
        return nil
    }

    private mutating func completeWork() {
        completedStations += 1
        let station = routine.stations[stationIndex]
        if hasAnotherWorkPhase && station.restSeconds > 0 {
            phase = .rest
            remainingSeconds = station.restSeconds
        } else if hasAnotherWorkPhase {
            moveToNextWork()
        } else {
            phase = .finished
            remainingSeconds = 0
            isPaused = false
        }
    }

    private mutating func moveToNextWork() {
        if stationIndex + 1 < routine.stations.count {
            stationIndex += 1
        } else {
            round += 1
            stationIndex = 0
        }
        phase = .work
        remainingSeconds = routine.stations[stationIndex].workSeconds
    }
}
