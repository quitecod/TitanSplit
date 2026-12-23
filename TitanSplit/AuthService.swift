import AuthenticationServices
import CryptoKit
import Foundation
import Security

#if canImport(UIKit)
import UIKit
#endif

// MARK: - Auth Models

enum AuthProvider: String, Codable, Hashable, Sendable {
    case email
    case google
    case localVault
}

struct AuthSession: Codable, Hashable, Sendable {
    let userId: String
    let email: String
    let fullName: String
    let accessToken: String
    let refreshToken: String
    let provider: AuthProvider
}

enum AuthError: LocalizedError {
    case invalidEmail
    case weakPassword
    case wrongCredentials
    case accountAlreadyExists
    case googleNotConfigured
    case cancelled
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            "Please enter a valid email address (e.g. name@gmail.com)."
        case .weakPassword:
            "Password must be at least 6 characters."
        case .wrongCredentials:
            "Invalid email or password. Please check your credentials."
        case .accountAlreadyExists:
            "An account with this email already exists. Try signing in instead."
        case .googleNotConfigured:
            "Add your Supabase URL & Anon Key in CloudConfig.swift (with Google OAuth enabled) to use Continue with Google."
        case .cancelled:
            "Sign-in was cancelled."
        case .serverError(let msg):
            msg
        }
    }
}

// MARK: - Keychain Session Store

enum KeychainStore {
    private static let service = "com.balwantsinghpersonalteam.TitanSplit.auth"
    private static let account = "currentSession"

    static func save(_ session: AuthSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        var attrs = query
        attrs[kSecValueData as String] = data
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attrs as CFDictionary, nil)
    }

    static func load() -> AuthSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(AuthSession.self, from: data)
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Auth Service (Supabase Auth + Local Multi-Account Vault Fallback)

@MainActor
final class AuthService {
    static let shared = AuthService()

    private struct LocalAccountRecord: Codable {
        let userId: String
        let email: String
        let fullName: String
        let passwordHash: String
    }

    private var localAccountsURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("titanSplit_accounts.json")
    }

    private init() {}

    func signUp(email rawEmail: String, password: String, fullName: String) async throws -> AuthSession {
        let email = rawEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard isValidEmail(email) else { throw AuthError.invalidEmail }
        guard password.count >= 6 else { throw AuthError.weakPassword }

        if CloudConfig.isConfigured, let base = CloudConfig.baseURL {
            return try await supabaseSignUp(baseURL: base, email: email, password: password, fullName: fullName)
        } else {
            return try localSignUp(email: email, password: password, fullName: fullName)
        }
    }

    func signIn(email rawEmail: String, password: String) async throws -> AuthSession {
        let email = rawEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard isValidEmail(email) else { throw AuthError.invalidEmail }
        guard !password.isEmpty else { throw AuthError.wrongCredentials }

        if CloudConfig.isConfigured, let base = CloudConfig.baseURL {
            return try await supabaseSignIn(baseURL: base, email: email, password: password)
        } else {
            return try localSignIn(email: email, password: password)
        }
    }

    #if os(iOS)
    func signInWithGoogle() async throws -> AuthSession {
        guard CloudConfig.isConfigured, let base = CloudConfig.baseURL else {
            throw AuthError.googleNotConfigured
        }

        let redirectURI = "\(CloudConfig.oauthCallbackScheme)://auth-callback"
        var comps = URLComponents(url: base.appendingPathComponent("auth/v1/authorize"), resolvingAgainstBaseURL: false)
        comps?.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: redirectURI)
        ]
        guard let authURL = comps?.url else {
            throw AuthError.serverError("Invalid OAuth URL.")
        }

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: CloudConfig.oauthCallbackScheme
            ) { url, error in
                if let error {
                    let nsErr = error as NSError
                    if nsErr.code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        continuation.resume(throwing: AuthError.cancelled)
                    } else {
                        continuation.resume(throwing: AuthError.serverError(error.localizedDescription))
                    }
                    return
                }
                guard let url else {
                    continuation.resume(throwing: AuthError.cancelled)
                    return
                }
                continuation.resume(returning: url)
            }
            session.presentationContextProvider = WebAuthPresenter.shared
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }

        // Parse fragment (#access_token=...&refresh_token=...)
        let fragment = callbackURL.fragment ?? callbackURL.query ?? ""
        var params: [String: String] = [:]
        for pair in fragment.split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1)
            if kv.count == 2 {
                params[String(kv[0])] = String(kv[1]).removingPercentEncoding ?? String(kv[1])
            }
        }

        guard let accessToken = params["access_token"], !accessToken.isEmpty else {
            throw AuthError.serverError("Could not read Google sign-in token.")
        }
        let refreshToken = params["refresh_token"] ?? ""

        let userInfo = try await fetchSupabaseUser(baseURL: base, accessToken: accessToken)
        let authSession = AuthSession(
            userId: userInfo.id,
            email: userInfo.email,
            fullName: userInfo.fullName,
            accessToken: accessToken,
            refreshToken: refreshToken,
            provider: .google
        )
        KeychainStore.save(authSession)
        return authSession
    }
    #endif

    func signOut() {
        KeychainStore.clear()
    }

    // MARK: - Supabase REST Auth

    private struct SupabaseAuthResponse: Decodable {
        struct UserMetadata: Decodable {
            let full_name: String?
            let name: String?
        }
        struct UserObj: Decodable {
            let id: String
            let email: String?
            let user_metadata: UserMetadata?
        }
        let access_token: String?
        let refresh_token: String?
        let user: UserObj?
        let error_description: String?
        let msg: String?
    }

    private func supabaseSignUp(baseURL: URL, email: String, password: String, fullName: String) async throws -> AuthSession {
        var req = URLRequest(url: baseURL.appendingPathComponent("auth/v1/signup"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(CloudConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")

        let payload: [String: Any] = [
            "email": email,
            "password": password,
            "data": ["full_name": fullName]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        let httpStatus = (response as? HTTPURLResponse)?.statusCode ?? 500
        let decoded = try? JSONDecoder().decode(SupabaseAuthResponse.self, from: data)

        guard (200..<300).contains(httpStatus), let user = decoded?.user else {
            let msg = decoded?.error_description ?? decoded?.msg ?? "Could not create account (HTTP \(httpStatus))."
            throw AuthError.serverError(msg)
        }

        let session = AuthSession(
            userId: user.id,
            email: user.email ?? email,
            fullName: fullName,
            accessToken: decoded?.access_token ?? "",
            refreshToken: decoded?.refresh_token ?? "",
            provider: .email
        )
        KeychainStore.save(session)
        return session
    }

    private func supabaseSignIn(baseURL: URL, email: String, password: String) async throws -> AuthSession {
        var comps = URLComponents(url: baseURL.appendingPathComponent("auth/v1/token"), resolvingAgainstBaseURL: false)
        comps?.queryItems = [URLQueryItem(name: "grant_type", value: "password")]
        guard let url = comps?.url else { throw AuthError.serverError("Invalid auth URL.") }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(CloudConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["email": email, "password": password])

        let (data, response) = try await URLSession.shared.data(for: req)
        let httpStatus = (response as? HTTPURLResponse)?.statusCode ?? 500
        let decoded = try? JSONDecoder().decode(SupabaseAuthResponse.self, from: data)

        guard (200..<300).contains(httpStatus), let user = decoded?.user, let token = decoded?.access_token else {
            if httpStatus == 400 || httpStatus == 401 {
                throw AuthError.wrongCredentials
            }
            let msg = decoded?.error_description ?? decoded?.msg ?? "Sign-in failed (HTTP \(httpStatus))."
            throw AuthError.serverError(msg)
        }

        let name = user.user_metadata?.full_name ?? user.user_metadata?.name ?? ""
        let session = AuthSession(
            userId: user.id,
            email: user.email ?? email,
            fullName: name,
            accessToken: token,
            refreshToken: decoded?.refresh_token ?? "",
            provider: .email
        )
        KeychainStore.save(session)
        return session
    }

    private func fetchSupabaseUser(baseURL: URL, accessToken: String) async throws -> (id: String, email: String, fullName: String) {
        var req = URLRequest(url: baseURL.appendingPathComponent("auth/v1/user"))
        req.httpMethod = "GET"
        req.setValue(CloudConfig.supabaseAnonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, _) = try await URLSession.shared.data(for: req)
        let user = try JSONDecoder().decode(SupabaseAuthResponse.UserObj.self, from: data)
        let name = user.user_metadata?.full_name ?? user.user_metadata?.name ?? ""
        return (user.id, user.email ?? "", name)
    }

    // MARK: - Local Multi-Account Vault Fallback (Offline / Pre-Supabase)

    private func localSignUp(email: String, password: String, fullName: String) throws -> AuthSession {
        var accounts = loadLocalAccounts()
        if accounts.contains(where: { $0.email == email }) {
            throw AuthError.accountAlreadyExists
        }

        let userId = hashString("uid:\(email)").prefix(24)
        let record = LocalAccountRecord(
            userId: String(userId),
            email: email,
            fullName: fullName,
            passwordHash: hashString("\(email)::\(password)")
        )
        accounts.append(record)
        saveLocalAccounts(accounts)

        let session = AuthSession(
            userId: record.userId,
            email: record.email,
            fullName: record.fullName,
            accessToken: "local_\(record.userId)",
            refreshToken: "",
            provider: .localVault
        )
        KeychainStore.save(session)
        return session
    }

    private func localSignIn(email: String, password: String) throws -> AuthSession {
        let accounts = loadLocalAccounts()
        let expectedHash = hashString("\(email)::\(password)")
        guard let match = accounts.first(where: { $0.email == email && $0.passwordHash == expectedHash }) else {
            throw AuthError.wrongCredentials
        }

        let session = AuthSession(
            userId: match.userId,
            email: match.email,
            fullName: match.fullName,
            accessToken: "local_\(match.userId)",
            refreshToken: "",
            provider: .localVault
        )
        KeychainStore.save(session)
        return session
    }

    private func loadLocalAccounts() -> [LocalAccountRecord] {
        guard let data = try? Data(contentsOf: localAccountsURL),
              let list = try? JSONDecoder().decode([LocalAccountRecord].self, from: data) else {
            return []
        }
        return list
    }

    private func saveLocalAccounts(_ accounts: [LocalAccountRecord]) {
        if let data = try? JSONEncoder().encode(accounts) {
            try? data.write(to: localAccountsURL, options: .atomic)
        }
    }

    private func hashString(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func isValidEmail(_ email: String) -> Bool {
        let parts = email.split(separator: "@")
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".")
    }
}

#if os(iOS)
@MainActor
private final class WebAuthPresenter: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = WebAuthPresenter()

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
    }
}
#endif
