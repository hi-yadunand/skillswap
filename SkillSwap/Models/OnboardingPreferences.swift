import Foundation

struct OnboardingPreferences: Decodable, Equatable {
    var teaches: [Int: Skill.Level] = [:]
    var learns: Set<Int> = []
    var interests: Set<SkillCategory> = []
    var availability: [Availability] = []
    var groups: Set<UUID> = []
}
