import SwiftUI

struct SkillProfileSection: View {
    let title: String
    let entries: [UserSkill]
    let state: AppState

    var body: some View {
        if !entries.isEmpty {
            Section(title) {
                ForEach(entries) { entry in
                    let name = state.skillName(for: entry.skillID)
                    if !name.isEmpty {
                        if entry.type == .teach {
                            LabeledContent(name, value: entry.level.rawValue.capitalized)
                        } else {
                            Text(name)
                        }
                    }
                }
            }
        }
    }
}
