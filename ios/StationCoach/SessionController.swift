import Foundation
import StationCoachCore

@MainActor
final class SessionController: ObservableObject, Identifiable {
    let id = UUID()
    @Published private(set) var engine: SessionEngine
    let startedAt: Date
    private var timer: Timer?

    init?(routine: Routine, startedAt: Date = Date()) {
        guard let engine = SessionEngine(routine: routine) else { return nil }
        self.engine = engine
        self.startedAt = startedAt
    }

    func start() {
        guard timer == nil, engine.phase != .finished else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func togglePause() {
        engine.togglePause()
    }

    func skip() {
        engine.skip()
        stopIfFinished()
    }

    func end() {
        engine.end()
        stop()
    }

    func makeLog() -> SessionLog? {
        engine.makeLog(id: UUID().uuidString, startedAt: startedAt, finishedAt: Date())
    }

    private func tick() {
        engine.tick()
        stopIfFinished()
    }

    private func stopIfFinished() {
        if engine.phase == .finished {
            stop()
        }
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
    }
}
