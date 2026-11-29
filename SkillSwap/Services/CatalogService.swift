import Foundation
import Supabase

@MainActor
protocol CatalogService {
    func events() async throws -> [Event]
    func groups() async throws -> [Group]
}

struct LiveCatalogService: CatalogService {
    let client: SupabaseClient

    func events() async throws -> [Event] {
        try await client.from("events").select().order("starts_at").execute().value
    }

    func groups() async throws -> [Group] {
        try await client.from("groups").select().order("name").execute().value
    }
}

struct MockCatalogService: CatalogService {
    let seed: DemoSeed

    func events() async throws -> [Event] { seed.events }
    func groups() async throws -> [Group] { seed.groups }
}
