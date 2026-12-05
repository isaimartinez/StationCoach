import Foundation

public enum CatalogError: Error, Equatable, CustomStringConvertible {
    case emptyCatalog
    case duplicateRoutineID(String)
    case invalidRoutine(String)

    public var description: String {
        switch self {
        case .emptyCatalog:
            return "The routine catalog is empty."
        case .duplicateRoutineID(let id):
            return "Duplicate routine id \(id)."
        case .invalidRoutine(let id):
            return "Routine \(id) is not coachable."
        }
    }
}

public enum Catalog {
    public static func load(from data: Data) throws -> [Routine] {
        let routines: [Routine]
        do {
            routines = try JSONDecoder().decode([Routine].self, from: data)
        } catch {
            throw CatalogError.emptyCatalog
        }
        guard !routines.isEmpty else { throw CatalogError.emptyCatalog }

        var seen = Set<String>()
        for routine in routines {
            guard seen.insert(routine.id).inserted else {
                throw CatalogError.duplicateRoutineID(routine.id)
            }
            guard SessionEngine(routine: routine) != nil else {
                throw CatalogError.invalidRoutine(routine.id)
            }
        }
        return routines
    }

    /// Walks up from `sourceFile` until it finds `shared/routines.json`.
    public static func loadSharedFile(relativeTo sourceFile: String) throws -> [Routine] {
        var directory = URL(fileURLWithPath: sourceFile).deletingLastPathComponent()
        for _ in 0..<8 {
            let candidate = directory.appendingPathComponent("shared/routines.json")
            if FileManager.default.fileExists(atPath: candidate.path) {
                return try load(from: Data(contentsOf: candidate))
            }
            directory.deleteLastPathComponent()
        }
        throw CatalogError.emptyCatalog
    }
}
