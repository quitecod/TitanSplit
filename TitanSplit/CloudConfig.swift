import Foundation

/// Configure your Supabase project credentials to enable cross-device cloud sync
/// and Google (Gmail) OAuth login across iPhones.
///
/// Leave empty to run in **Local Multi-Account Vault Mode** (works immediately offline
/// with per-Gmail isolated accounts on this device).
enum CloudConfig {
    /// Your Supabase Project URL (e.g. from Project Settings -> API -> Project URL)
    static let supabaseURL: String = ""

    /// Your Supabase public anon key (safe for iOS client with Row Level Security enabled)
    static let supabaseAnonKey: String = ""

    /// Custom callback scheme used by ASWebAuthenticationSession for Google Sign-In
    static let oauthCallbackScheme: String = "titansplit"

    static var isConfigured: Bool {
        !supabaseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !supabaseAnonKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static var baseURL: URL? {
        URL(string: supabaseURL.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
