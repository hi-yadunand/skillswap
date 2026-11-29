import Foundation
import Supabase

@MainActor
protocol SettingsService {
    func deletionRequested() async throws -> Bool
    func requestDeletion() async throws
}

struct LiveSettingsService: SettingsService {
    let client: SupabaseClient

    func deletionRequested() async throws -> Bool {
        let entries: [Request] = try await client.from("account_deletion_requests")
            .select("requested_at").limit(1).execute().value
        return !entries.isEmpty
    }

    func requestDeletion() async throws {
        try await client.rpc("request_account_deletion").execute()
    }

    private struct Request: Decodable { let requested_at: Date }
}

final class MockSettingsService: SettingsService {
    private var requested = false

    func deletionRequested() async throws -> Bool { requested }
    func requestDeletion() async throws { requested = true }
}
