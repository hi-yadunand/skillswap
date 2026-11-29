import Supabase

@MainActor
protocol SkillService {
    func skills() async throws -> [Skill]
}

struct LiveSkillService: SkillService {
    let client: SupabaseClient

    func skills() async throws -> [Skill] {
        try await client.from("skills").select().order("name").execute().value
    }
}

struct MockSkillService: SkillService {
    func skills() async throws -> [Skill] { DemoSeed.skills }
}
