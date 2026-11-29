enum SkillCategory: String, CaseIterable, Codable, Identifiable {
    case music = "Music"
    case coding = "Coding"
    case cooking = "Cooking"
    case languages = "Languages"
    case design = "Design"
    case fitness = "Fitness"
    case academics = "Academics"
    case photography = "Photography"
    case business = "Business"
    case crafts = "Crafts"

    var id: Self { self }

    var icon: String {
        switch self {
        case .music: "music.note"
        case .coding: "laptopcomputer"
        case .cooking: "fork.knife"
        case .languages: "globe"
        case .design: "paintpalette"
        case .fitness: "figure.yoga"
        case .academics: "graduationcap"
        case .photography: "camera"
        case .business: "briefcase"
        case .crafts: "scissors"
        }
    }
}
