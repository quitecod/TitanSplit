import Foundation

struct RemoteStatePayload: Codable, Sendable {
    var sessions: [WorkoutSessionLog]
    var records: [PersonalRecord]
    var restDayChecklist: [String]
}

struct SaveSessionRequest: Encodable, Sendable {
    var session: WorkoutSessionLog
    var records: [PersonalRecord]
}

struct ChecklistRequest: Encodable, Sendable {
    var restDayChecklist: [String]
}

struct HealthResponse: Decodable, Sendable {
    var status: String
    var db: String?
}

enum APIClientError: LocalizedError {
    case invalidURL
    case serverError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL."
        case .serverError(let code, let body):
            return "Server returned \(code): \(body)"
        }
    }
}

final class APIClient: Sendable {
    static let baseURLKey = "titansplit_api_base_url"
    static let apiKeyStorageKey = "titansplit_api_key"
    static let defaultBaseURL = "http://localhost:3000"

    var baseURLString: String {
        let saved = UserDefaults.standard.string(forKey: Self.baseURLKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let saved, !saved.isEmpty {
            return saved.hasSuffix("/") ? String(saved.dropLast()) : saved
        }
        return Self.defaultBaseURL
    }

    var apiKey: String {
        UserDefaults.standard.string(forKey: Self.apiKeyStorageKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var encoder: JSONEncoder {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        return enc
    }

    private var decoder: JSONDecoder {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)

            let withFractional = ISO8601DateFormatter()
            withFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = withFractional.date(from: str) {
                return date
            }

            let standard = ISO8601DateFormatter()
            standard.formatOptions = [.withInternetDateTime]
            if let date = standard.date(from: str) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot decode ISO8601 date: \(str)"
            )
        }
        return dec
    }

    private func makeRequest(path: String, method: String = "GET", body: Data? = nil) throws -> URLRequest {
        guard let url = URL(string: "\(baseURLString)\(path)") else {
            throw APIClientError.invalidURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 60 // Render free tier cold start can take ~30-50s
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !apiKey.isEmpty {
            req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        }
        req.httpBody = body
        return req
    }

    func checkHealth() async throws -> HealthResponse {
        let req = try makeRequest(path: "/health")
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validate(resp, data: data)
        return try decoder.decode(HealthResponse.self, from: data)
    }

    func fetchState() async throws -> RemoteStatePayload {
        let req = try makeRequest(path: "/api/state")
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validate(resp, data: data)
        return try decoder.decode(RemoteStatePayload.self, from: data)
    }

    func saveSession(_ session: WorkoutSessionLog, records: [PersonalRecord]) async throws {
        let payload = SaveSessionRequest(session: session, records: records)
        let data = try encoder.encode(payload)
        let req = try makeRequest(path: "/api/sessions", method: "POST", body: data)
        let (respData, resp) = try await URLSession.shared.data(for: req)
        try validate(resp, data: respData)
    }

    func clearSessions() async throws {
        let req = try makeRequest(path: "/api/sessions", method: "DELETE")
        let (respData, resp) = try await URLSession.shared.data(for: req)
        try validate(resp, data: respData)
    }

    func updateChecklist(_ items: [String]) async throws {
        let data = try encoder.encode(ChecklistRequest(restDayChecklist: items))
        let req = try makeRequest(path: "/api/checklist", method: "PUT", body: data)
        let (respData, resp) = try await URLSession.shared.data(for: req)
        try validate(resp, data: respData)
    }

    private func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw APIClientError.serverError(http.statusCode, text)
        }
    }
}
