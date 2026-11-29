struct UserSkill: Decodable, Identifiable {
    enum Kind: String, Decodable { case teach, learn }

    let skillID: Int
    let type: Kind
    let level: Skill.Level

    var id: String { "\(type.rawValue)-\(skillID)" }

    enum CodingKeys: String, CodingKey {
        case type, level
        case skillID = "skill_id"
    }
}
