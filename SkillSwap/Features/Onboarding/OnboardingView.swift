import SwiftUI

struct OnboardingView: View {
    let state: AppState
    let profile: Profile
    @State private var draft = OnboardingDraft()
    @State private var query = ""
    @State private var page = Page.profile

    private enum Page { case profile, skills, interests, schedule, groups }

    var body: some View {
        NavigationStack {
            Form {
                switch page {
                case .profile: profileFields
                case .skills: skillFields
                case .interests: interestFields
                case .schedule: AvailabilityEditor(windows: $draft.availability)
                case .groups: groupFields
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                nextButton
                    .padding(Theme.Spacing.l)
                    .background(Theme.Colors.background)
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if let previousPage {
                        Button("Back") { page = previousPage }
                    } else {
                        Button(state.isDemo ? "Exit Demo" : "Log out") {
                            Task { await state.signOut() }
                        }
                    }
                }
            }
            .task {
                draft.name = profile.name
                draft.city = profile.city
                await state.loadSkills()
            }
        }
    }

    @ViewBuilder
    private var nextButton: some View {
        if let nextPage {
            PrimaryButton(title: "Continue") { page = nextPage }
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : Theme.Colors.disabledOpacity)
        } else {
            PrimaryButton(title: "Finish setup") {
                Task { _ = await state.finishOnboarding(draft) }
            }
            .disabled(!draft.isValid || state.isBusy)
            .opacity(draft.isValid && !state.isBusy ? 1 : Theme.Colors.disabledOpacity)
        }
    }

    private var title: String {
        switch page {
        case .profile: "Your profile"
        case .skills: "Your skills"
        case .interests: "Your interests"
        case .schedule: "Availability"
        case .groups: "Join your first groups"
        }
    }

    private var previousPage: Page? {
        switch page {
        case .profile: nil
        case .skills: .profile
        case .interests: .skills
        case .schedule: .interests
        case .groups: .schedule
        }
    }

    private var nextPage: Page? {
        switch page {
        case .profile: .skills
        case .skills: .interests
        case .interests: .schedule
        case .schedule: .groups
        case .groups: nil
        }
    }

    private var canContinue: Bool {
        switch page {
        case .profile:
            (1...120).contains(draft.name.trimmed.count) && (1...120).contains(draft.city.trimmed.count)
        case .skills: !draft.learns.isEmpty
        default: true
        }
    }

    private var profileFields: some View {
        Section {
            TextField("Name", text: $draft.name).textContentType(.name)
            TextField("City", text: $draft.city).textContentType(.addressCity)
            PhotoPickerRow(photo: $draft.photo, state: state, subject: "profile")
        }
    }

    private var skillFields: some View {
        Section("Pick at least one skill to learn") {
            TextField("Find a skill", text: $query)
            if state.skills.isEmpty {
                Button("Reload skills") { Task { await state.loadSkills() } }
            }
            ForEach(state.skills.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }) { skill in
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text(skill.name).font(Theme.Typography.cardTitle)
                    Toggle("Learn \(skill.name)", isOn: membership(skill.id, in: $draft.learns))
                        .accessibilityIdentifier("learn-skill-\(skill.id)")
                    Picker("Teach \(skill.name)", selection: Binding(
                        get: { draft.teaches[skill.id] },
                        set: { draft.teaches[skill.id] = $0 }
                    )) {
                        Text("No").tag(nil as Skill.Level?)
                        ForEach(Skill.Level.allCases) { level in
                            Text(level.rawValue.capitalized).tag(Optional(level))
                        }
                    }
                }
            }
        }
    }

    private var interestFields: some View {
        Section("Choose your interests") {
            ForEach(SkillCategory.allCases) { category in
                Toggle(category.rawValue, isOn: membership(category, in: $draft.interests))
            }
        }
    }

    private var groupFields: some View {
        let suggestions = state.groups.sorted {
            let firstMatch = draft.learns.contains($0.skillID) || draft.interests.contains($0.category)
            let secondMatch = draft.learns.contains($1.skillID) || draft.interests.contains($1.category)
            return firstMatch == secondMatch ? $0.name < $1.name : firstMatch
        }
        return Section {
            if suggestions.isEmpty { Text("Groups will appear here when they’re available.") }
            ForEach(suggestions) { group in
                Toggle(group.name, isOn: membership(group.id, in: $draft.groups))
            }
        }
    }

    private func membership<Value: Hashable>(_ value: Value, in values: Binding<Set<Value>>) -> Binding<Bool> {
        Binding(
            get: { values.wrappedValue.contains(value) },
            set: { selected in
                if selected {
                    values.wrappedValue.insert(value)
                } else {
                    values.wrappedValue.remove(value)
                }
            }
        )
    }
}
