import Foundation

/// Supabase project configuration for cross-device cloud sync
/// and Google (Gmail) OAuth login across iPhones.
///
/// The publishable key is safe for client apps when Row Level Security (RLS)
/// from `supabase/schema.sql` is enabled on `public.user_backups`.
enum CloudConfig {
    /// Supabase Project host (without scheme or `/rest/v1` path)
    static let supabaseHost: String = "ltyddzjxukvbcevorkug.supabase.co"

    /// Supabase public publishable key (safe for iOS client with RLS enabled)
    static let supabaseAnonKey: String = "sb_publishable_nM5yeZoYwowqmTV4Oc8hAQ_f9JirE0u"

    /// Custom callback scheme used by ASWebAuthenticationSession for Google Sign-In
    static let oauthCallbackScheme: String = "titansplit"

    static var isConfigured: Bool {
        !supabaseHost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !supabaseAnonKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static var baseURL: URL? {
        guard isConfigured else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = supabaseHost.trimmingCharacters(in: .whitespacesAndNewlines)
        return components.url
    }
}
