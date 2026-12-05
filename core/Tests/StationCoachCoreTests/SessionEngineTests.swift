import XCTest
@testable import StationCoachCore

final class SessionEngineTests: XCTestCase {
    func testRejectsARoutineThatCannotBeCoached() {
        XCTAssertNil(SessionEngine(routine: Routine(id: "x", title: "X", summary: "", rounds: 0, stations: [station()])))
        XCTAssertNil(SessionEngine(routine: Routine(id: "x", title: "X", summary: "", rounds: 1, stations: [])))
        XCTAssertNil(SessionEngine(routine: Routine(
            id: "x",
            title: "X",
            summary: "",
            rounds: 1,
            stations: [Station(id: "a", name: "A", cue: "", workSeconds: 0, restSeconds: 5)]
        )))
        XCTAssertNil(SessionEngine(routine: Routine(
            id: "x",
            title: "X",
            summary: "",
            rounds: 1,
            stations: [station(id: "a"), station(id: "a")]
        )))
    }

    func testFinalRestIsNotCoached() {
        var engine = SessionEngine(routine: Routine(
            id: "one",
            title: "One",
            summary: "",
            rounds: 1,
            stations: [Station(id: "a", name: "Push-ups", cue: "Brace.", workSeconds: 10, restSeconds: 50)]
        ))!

        XCTAssertEqual(engine.routine.plannedSeconds, 10)
        XCTAssertEqual(engine.upcoming, "Finish")
        tick(&engine, times: 9)
        XCTAssertEqual(engine.phase, .work)
        XCTAssertEqual(engine.remainingSeconds, 1)
        engine.tick()
        XCTAssertEqual(engine.phase, .finished)
        XCTAssertEqual(engine.elapsedSeconds, 10)
        XCTAssertEqual(engine.completedStations, 1)
        XCTAssertEqual(engine.remainingClock, "0:00")
    }

    func testRestSitsBetweenStationsAndBetweenRounds() {
        var engine = SessionEngine(routine: Routine(
            id: "two",
            title: "Two",
            summary: "",
            rounds: 2,
            stations: [Station(id: "a", name: "Push-ups", cue: "Brace.", workSeconds: 10, restSeconds: 50)]
        ))!

        XCTAssertEqual(engine.routine.plannedSeconds, 70)
        tick(&engine, times: 10)
        XCTAssertEqual(engine.phase, .rest)
        XCTAssertEqual(engine.remainingSeconds, 50)
        XCTAssertEqual(engine.upcoming, "Push-ups")
        XCTAssertEqual(engine.completedStations, 1)

        tick(&engine, times: 50)
        XCTAssertEqual(engine.phase, .work)
        XCTAssertEqual(engine.round, 2)
        XCTAssertEqual(engine.remainingSeconds, 10)

        tick(&engine, times: 10)
        XCTAssertEqual(engine.phase, .finished)
        XCTAssertEqual(engine.elapsedSeconds, 70)
        XCTAssertEqual(engine.completedStations, 2)
    }

    func testZeroRestSkipsTheRestPhase() {
        var engine = SessionEngine(routine: Routine(
            id: "flow",
            title: "Flow",
            summary: "",
            rounds: 1,
            stations: [
                Station(id: "a", name: "First", cue: "", workSeconds: 2, restSeconds: 0),
                Station(id: "b", name: "Second", cue: "", workSeconds: 2, restSeconds: 5),
            ]
        ))!

        XCTAssertEqual(engine.upcoming, "Second")
        tick(&engine, times: 2)
        XCTAssertEqual(engine.phase, .work)
        XCTAssertEqual(engine.currentStation?.name, "Second")
        tick(&engine, times: 2)
        XCTAssertEqual(engine.phase, .finished)
        XCTAssertEqual(engine.elapsedSeconds, engine.routine.plannedSeconds)
    }

    func testPauseFreezesTheClock() {
        var engine = SessionEngine(routine: Routine(
            id: "one",
            title: "One",
            summary: "",
            rounds: 1,
            stations: [station(work: 30, rest: 10)]
        ))!

        engine.tick()
        engine.togglePause()
        engine.tick()
        engine.tick()
        XCTAssertTrue(engine.isPaused)
        XCTAssertEqual(engine.elapsedSeconds, 1)
        XCTAssertEqual(engine.remainingSeconds, 29)
        engine.togglePause()
        engine.tick()
        XCTAssertEqual(engine.elapsedSeconds, 2)
        XCTAssertEqual(engine.remainingSeconds, 28)
    }

    func testSkipWhilePausedKeepsThePause() {
        var engine = SessionEngine(routine: Routine(
            id: "one",
            title: "One",
            summary: "",
            rounds: 1,
            stations: [
                station(id: "a", name: "First", work: 20, rest: 8),
                station(id: "b", name: "Second", work: 15, rest: 0),
            ]
        ))!

        engine.togglePause()
        engine.skip()
        XCTAssertEqual(engine.phase, .rest)
        XCTAssertEqual(engine.remainingSeconds, 8)
        XCTAssertTrue(engine.isPaused)
        XCTAssertEqual(engine.elapsedSeconds, 0)
        engine.skip()
        XCTAssertEqual(engine.currentStation?.name, "Second")
        XCTAssertEqual(engine.phase, .work)
        XCTAssertEqual(engine.remainingSeconds, 15)
        XCTAssertTrue(engine.isPaused)
    }

    func testRunningEveryTickMatchesThePlannedLength() throws {
        let routines = try Catalog.loadSharedFile(relativeTo: #filePath)
        for routine in routines {
            var engine = try XCTUnwrap(SessionEngine(routine: routine))
            var guardRail = 0
            while engine.phase != .finished {
                engine.tick()
                guardRail += 1
                XCTAssertLessThan(guardRail, 20_000)
            }
            XCTAssertEqual(engine.elapsedSeconds, routine.plannedSeconds)
            XCTAssertEqual(engine.completedStations, routine.rounds * routine.stations.count)
        }
    }

    func testEndKeepsOnlyFinishedStations() {
        var engine = SessionEngine(routine: Routine(
            id: "one",
            title: "One",
            summary: "",
            rounds: 3,
            stations: [station(work: 10, rest: 5), station(id: "b", work: 10, rest: 5)]
        ))!
        tick(&engine, times: 10)
        XCTAssertEqual(engine.phase, .rest)
        engine.end()
        XCTAssertEqual(engine.phase, .finished)
        XCTAssertEqual(engine.completedStations, 1)
        XCTAssertEqual(engine.remainingSeconds, 0)
        XCTAssertFalse(engine.isPaused)

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let log = engine.makeLog(id: "log-1", startedAt: start, finishedAt: start.addingTimeInterval(30))
        XCTAssertEqual(log?.completedStations, 1)
        XCTAssertEqual(log?.elapsedSeconds, 10)
        XCTAssertEqual(log?.reachedRound, 1)
        XCTAssertNil(engine.makeLog(id: "", startedAt: start, finishedAt: start))
    }

    func testClockFormat() {
        var engine = SessionEngine(routine: Routine(
            id: "one",
            title: "One",
            summary: "",
            rounds: 1,
            stations: [station(work: 65, rest: 0)]
        ))!
        XCTAssertEqual(engine.remainingClock, "1:05")
        engine.tick()
        XCTAssertEqual(engine.remainingClock, "1:04")
    }

    private func station(
        id: String = "a",
        name: String = "Station",
        work: Int = 10,
        rest: Int = 5
    ) -> Station {
        Station(id: id, name: name, cue: "Move well.", workSeconds: work, restSeconds: rest)
    }

    private func tick(_ engine: inout SessionEngine, times: Int) {
        for _ in 0..<times {
            engine.tick()
        }
    }
}
