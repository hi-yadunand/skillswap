import Foundation

struct Group: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var description: String
    var skillID: Int
    var category: SkillCategory
    var city: String
    var coverURL: URL?
    var isOnline: Bool
    var createdBy: UUID
    var memberCount: Int

    enum CodingKeys: String, CodingKey {
        case id, name, description, category, city
        case skillID = "skill_id"
        case coverURL = "cover_url"
        case isOnline = "is_online"
        case createdBy = "created_by"
        case memberCount = "member_count"
    }
}
