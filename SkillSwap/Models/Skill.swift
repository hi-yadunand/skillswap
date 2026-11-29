struct Skill: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let category: SkillCategory

    enum Level: String, Codable, CaseIterable, Identifiable {
        case beginner, intermediate, advanced

        var id: Self { self }
    }
}
