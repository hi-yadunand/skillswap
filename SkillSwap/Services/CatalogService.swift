import Supabase

@MainActor
protocol CatalogService {
    func events() async throws -> [Event]
    func groups() async throws -> [Group]
    func people() async throws -> [PublicProfile]
    func recommendations(ranking: CatalogRanking, events: [Event]) async throws -> Recommendations
}

struct Recommendations {
    let events: [Event]
    let groups: [Group]
}

struct LiveCatalogService: CatalogService {
    let client: SupabaseClient

    func events() async throws -> [Event] {
        try await client.from("events").select().order("starts_at").execute().value
    }

    func groups() async throws -> [Group] {
        try await client.from("groups").select().order("name").execute().value
    }

    func people() async throws -> [PublicProfile] {
        try await client.from("profiles")
            .select("id,name,city,bio,photo_url,is_verified,avg_rating,review_count")
            .order("name").execute().value
    }

    func recommendations(ranking: CatalogRanking, events: [Event]) async throws -> Recommendations {
        async let events: [Event] = client.rpc("get_recommended_events").execute().value
        async let groups: [Group] = client.rpc("get_recommended_groups").execute().value
        return try await Recommendations(events: events, groups: groups)
    }
}

final class MockCatalogService: CatalogService {
    let seed: DemoSeed
    var eventRecords: [Event]
    var groupRecords: [Group]
    var personRecords: [PublicProfile]

    init(seed: DemoSeed) {
        self.seed = seed
        eventRecords = seed.events
        groupRecords = seed.groups
        personRecords = seed.people
    }

    func events() async throws -> [Event] { eventRecords }
    func groups() async throws -> [Group] { groupRecords }
    func people() async throws -> [PublicProfile] { personRecords }
    func recommendations(ranking: CatalogRanking, events: [Event]) async throws -> Recommendations {
        Recommendations(events: ranking.recommendedEvents(from: events), groups: ranking.recommendedGroups())
    }
}
