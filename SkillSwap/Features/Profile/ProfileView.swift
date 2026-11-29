import SwiftUI

struct ProfileView: View {
    let state: AppState
    let profile: Profile

    var body: some View {
        List {
            Section {
                HStack(spacing: Theme.Spacing.m) {
                    AvatarView(name: profile.name, url: profile.photoURL, localPhoto: state.demoPhoto)
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text(profile.name).font(Theme.Typography.sectionTitle).foregroundStyle(Theme.Colors.brandDeep)
                        Text(profile.city).font(Theme.Typography.meta).foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
                if !profile.bio.isEmpty { Text(profile.bio) }
                NavigationLink {
                    WalletView(state: state)
                } label: {
                    Label("\(profile.credits) credits", systemImage: "circle.hexagongrid.fill")
                }
                .accessibilityLabel("Wallet, \(profile.credits) credits")
            }
            if !state.onboardingPreferences.teaches.isEmpty {
                Section("Skills I teach") {
                    ForEach(state.skills.filter { state.onboardingPreferences.teaches[$0.id] != nil }) { skill in
                        Text(skill.name)
                    }
                }
            }
            if !state.learnedSkillIDs.isEmpty {
                Section("Skills I want to learn") {
                    ForEach(state.skills.filter { state.learnedSkillIDs.contains($0.id) }) { skill in Text(skill.name) }
                }
            }
            let memberships = state.groups.filter { state.joinedGroupIDs.contains($0.id) }
            if !memberships.isEmpty {
                Section("My groups") {
                    ForEach(memberships) { group in CatalogGroupLink(state: state, group: group) }
                }
            }
            Section("Reviews") { ReviewList(state: state, personID: profile.id) }
            NavigationLink("Blocked people") { BlockedPeopleView(state: state) }
            Button(state.isDemo ? "Exit Demo mode" : "Log out") {
                Task { await state.signOut() }
            }
        }
        .navigationTitle("Profile")
    }
}
