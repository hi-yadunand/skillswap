import Supabase

enum SupabaseConnection {
    static func make(_ config: Config) -> SupabaseClient {
        SupabaseClient(supabaseURL: config.url, supabaseKey: config.anonKey)
    }
}
