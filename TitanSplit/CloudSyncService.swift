import Foundation

enum SyncStatus: Equatable, Sendable {
    case idle
    case syncing
    case synced(Date)
    case localOnly
    case error(String)

    var label: String {
        switch self {
        case .idle: "Ready"
        case .syncing: "Syncing..."
        case .synced(let date): "Synced \(date.formatted(date: .omitted, time: .shortened))"
        case .localOnly: "Local Account Vault"
        case .error(let msg): "Sync issue: \(msg)"
        }
    }
}

struct UserDataSnapshot: Codable, Sendable {
    var schemaVersion: Int = 3
    var profile: UserProfile?
    var plans: [WorkoutDayPlan]?
    var activeDrafts: [DayOfWeek: [UUID: [SetDraft]]]?
    var sessions: [WorkoutSessionLog]
    var records: [PersonalRecord]
    var restDayChecklist: [String]
    var updatedAt: Date = Date()
}

@MainActor
final class CloudSyncService {
    static let shared = CloudSyncService()

    private init() {}

    private func localVaultURL(for userId: String) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("titanSplit_vault_\(userId).json")
    }

    /// Saves snapshot to the per-user local vault and pushes to Supabase PostgreSQL when configured.
    func push(snapshot: UserDataSnapshot, session: AuthSession) async throws -> SyncStatus {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)
        try? data.write(to: localVaultURL(for: session.userId), options: .atomic)

        guard CloudConfig.isConfigured,
              let base = CloudConfig.baseURL,
              !session.accessToken.isEmpty,
              session.provider != .localVault else {
            return .localOnly
        }

        var comps = URLComponents(url: base.appendingPathComponent("rest/v1/user_backups"), resolvingAgainstBaseURL: false)
        comps?.queryItems = [URLQueryItem(name: "on_conflict", value: "user_id")]
        guard let url = comps?.url else { return .error("Invalid URL") }

        let payloadString = String(data: data, encoding: .utf8) ?? "{}"
        let bodyObj: [String: Any] = [
            "user_id": session.userId,
            "email": session.email,
            "payload_json": payloadString,
            "updated_at": ISO8601DateFormatter().string(from: snapshot.updatedAt)
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(CloudConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        req.httpBody = try JSONSerialization.data(withJSONObject: bodyObj)

        let (_, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 500
        guard (200..<300).contains(status) else {
            return .error("HTTP \(status)")
        }
        return .synced(Date())
    }

    /// Pulls the user's saved backup from Supabase PostgreSQL (or per-user local vault) on login.
    func pull(for session: AuthSession) async -> UserDataSnapshot? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        // 1. Try cloud database first when configured
        if CloudConfig.isConfigured,
           let base = CloudConfig.baseURL,
           !session.accessToken.isEmpty,
           session.provider != .localVault {
            var comps = URLComponents(url: base.appendingPathComponent("rest/v1/user_backups"), resolvingAgainstBaseURL: false)
            comps?.queryItems = [
                URLQueryItem(name: "user_id", value: "eq.\(session.userId)"),
                URLQueryItem(name: "select", value: "payload_json")
            ]

            if let url = comps?.url {
                var req = URLRequest(url: url)
                req.httpMethod = "GET"
                req.setValue(CloudConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
                req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")

                if let (data, response) = try? await URLSession.shared.data(for: req),
                   let status = (response as? HTTPURLResponse)?.statusCode,
                   (200..<300).contains(status) {
                    struct Row: Decodable { let payload_json: String }
                    if let rows = try? JSONDecoder().decode([Row].self, from: data),
                       let first = rows.first,
                       let payloadData = first.payload_json.data(using: .utf8),
                       let snapshot = try? decoder.decode(UserDataSnapshot.self, from: payloadData) {
                        // Cache locally too
                        try? payloadData.write(to: localVaultURL(for: session.userId), options: .atomic)
                        return snapshot
                    }
                }
            }
        }

        // 2. Fallback to per-user local vault
        if let localData = try? Data(contentsOf: localVaultURL(for: session.userId)),
           let snapshot = try? decoder.decode(UserDataSnapshot.self, from: localData) {
            return snapshot
        }

        return nil
    }
}
