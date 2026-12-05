import Foundation
import StationCoachCore

enum APIError: Error {
    case badStatus
}

struct APIClient {
    var baseURL: URL

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 12
        return URLSession(configuration: configuration)
    }()

    func health() async throws {
        let (_, response) = try await Self.session.data(from: endpoint("health"))
        try requireOK(response)
    }

    func routines() async throws -> [Routine] {
        let (data, response) = try await Self.session.data(from: endpoint("v1/routines"))
        try requireOK(response)
        return try JSONDecoder().decode(RoutineListPayload.self, from: data).routines
    }

    func submit(_ log: SessionLog) async throws {
        var request = URLRequest(url: endpoint("v1/sessions"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try StationJSON.encoder().encode(log)
        let (_, response) = try await Self.session.data(for: request)
        try requireOK(response)
    }

    private func endpoint(_ path: String) -> URL {
        baseURL.appending(path: path)
    }

    private func requireOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw APIError.badStatus
        }
    }
}

private struct RoutineListPayload: Decodable {
    var routines: [Routine]
}
