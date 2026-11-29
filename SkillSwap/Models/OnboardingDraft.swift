import Foundation

struct OnboardingDraft {
    var name = ""
    var city = ""
    var bio: String?
    var teaches: [Int: Skill.Level] = [:]
    var learns: Set<Int> = []
    var interests: Set<SkillCategory> = []
    var availability: [Availability] = []
    var groups: Set<UUID> = []
    var photo: Data?

    var isValid: Bool {
        (1...120).contains(name.trimmed.count) && (1...120).contains(city.trimmed.count)
            && (bio?.count ?? 0) <= 600 && !learns.isEmpty && availability.allSatisfy(\.isValid)
    }
}
