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
              !key.hasPrefix("YOUR_"), !Self.isSecretKey(key) else {
            return nil
        }
        self.url = endpoint
        self.anonKey = key
    }

    private static func isSecretKey(_ key: String) -> Bool {
        if key.hasPrefix("sb_secret_") { return true }
        let segments = key.split(separator: ".")
        guard segments.count == 3 else { return false }
        var body = segments[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        body += String(repeating: "=", count: (4 - body.count % 4) % 4)
        guard let bytes = Data(base64Encoded: body),
              let claims = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              let role = claims["role"] as? String else { return false }
        return role != "anon"
    }

    static func load(from bundle: Bundle = .main) -> Config? {
        Config(
            url: bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            anonKey: bundle.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String
        )
    }
}
