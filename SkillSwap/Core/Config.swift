import Foundation

struct Config: Equatable {
    let url: URL
    let anonKey: String

    init?(url: String?, anonKey: String?) {
        guard let url, let endpoint = URL(string: url),
              endpoint.scheme == "https", let host = endpoint.host,
              !host.lowercased().contains("your-project"),
              let key = anonKey?.trimmingCharacters(in: .whitespacesAndNewlines),
              !key.isEmpty, !key.hasPrefix("$("),
              !key.hasPrefix("YOUR_"), !key.hasPrefix("sb_secret_") else {
            return nil
        }
        self.url = endpoint
        self.anonKey = key
    }

    static func load(from bundle: Bundle = .main) -> Config? {
        Config(
            url: bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            anonKey: bundle.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String
        )
    }
}
