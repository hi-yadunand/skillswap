import Foundation
import Supabase

@MainActor
protocol SkillService {
    func skills() async throws -> [Skill]
    func preferenceList(for memberID: UUID) async throws -> [UserSkill]
}

struct LiveSkillService: SkillService {
    let client: SupabaseClient

    func skills() async throws -> [Skill] {
        try await client.from("skills").select().order("name").execute().value
    }

    func preferenceList(for memberID: UUID) async throws -> [UserSkill] {
        try await client.from("user_skills").select("skill_id,type,level")
            .eq("user_id", value: memberID).execute().value
    }
}

struct MockSkillService: SkillService {
    let seed: DemoSeed

    func skills() async throws -> [Skill] { DemoSeed.skills }

    func preferenceList(for memberID: UUID) async throws -> [UserSkill] {
        seed.groups.filter { $0.createdBy == memberID }.map {
            UserSkill(skillID: $0.skillID, type: .teach, level: .advanced)
        }
    }
}
