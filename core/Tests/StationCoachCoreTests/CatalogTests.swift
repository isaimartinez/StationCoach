import XCTest
@testable import StationCoachCore

final class CatalogTests: XCTestCase {
    func testSharedCatalogIsCoachable() throws {
        let routines = try Catalog.loadSharedFile(relativeTo: #filePath)
        XCTAssertEqual(routines.map(\.id), ["morning-reset", "strength-circuit", "desk-break"])

        let morning = try XCTUnwrap(routines.first { $0.id == "morning-reset" })
        XCTAssertEqual(morning.plannedSeconds, 655)
        XCTAssertEqual(morning.plannedMinutesRounded, 11)
        XCTAssertEqual(morning.plannedLengthLabel, "10 min 55 sec")

        let strength = try XCTUnwrap(routines.first { $0.id == "strength-circuit" })
        XCTAssertEqual(strength.plannedSeconds, 1020)
        XCTAssertEqual(strength.plannedLengthLabel, "17 min")

        let desk = try XCTUnwrap(routines.first { $0.id == "desk-break" })
        XCTAssertEqual(desk.plannedSeconds, 310)
        XCTAssertEqual(desk.plannedMinutesRounded, 5)
        XCTAssertEqual(desk.plannedLengthLabel, "5 min 10 sec")
    }

    func testDuplicateRoutineIdIsRejected() {
        let payload = """
        [
          {"id":"same","title":"A","summary":"","rounds":1,"stations":[
            {"id":"s","name":"S","cue":"C","workSeconds":10,"restSeconds":0}
          ]},
          {"id":"same","title":"B","summary":"","rounds":1,"stations":[
            {"id":"s","name":"S","cue":"C","workSeconds":10,"restSeconds":0}
          ]}
        ]
        """.data(using: .utf8)!
        XCTAssertThrowsError(try Catalog.load(from: payload)) { error in
            XCTAssertEqual(error as? CatalogError, .duplicateRoutineID("same"))
        }
    }

    func testLogbookOrdersNewestFirstAndReplacesTheSameId() throws {
        let older = log(id: "a", finishedOffset: 10)
        let newer = log(id: "b", finishedOffset: 50)
        let replacement = log(id: "a", finishedOffset: 80, elapsed: 99)

        var book = Logbook(entries: [older])
        book.record(newer)
        book.record(replacement)

        XCTAssertEqual(book.entries.map(\.id), ["a", "b"])
        XCTAssertEqual(book.entries[0].elapsedSeconds, 99)

        let restored = try Logbook.load(from: book.jsonData())
        XCTAssertEqual(restored, book)
    }

    private func log(id: String, finishedOffset: TimeInterval, elapsed: Int = 10) -> SessionLog {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        return SessionLog(
            id: id,
            routineId: "morning-reset",
            routineTitle: "Morning Reset",
            startedAt: start,
            finishedAt: start.addingTimeInterval(finishedOffset),
            elapsedSeconds: elapsed,
            completedStations: 1,
            reachedRound: 1
        )
    }
}
