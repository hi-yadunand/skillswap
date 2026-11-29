import Foundation

struct OnboardingDraft {
    var name = ""
    var city = ""
    var teaches: [Int: Skill.Level] = [:]
    var learns: Set<Int> = []
    var interests: Set<SkillCategory> = []
    var availability: [Availability] = []
    var groups: Set<UUID> = []
    var photo: Data?

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !learns.isEmpty && availability.allSatisfy(\.isValid)
    }
}
