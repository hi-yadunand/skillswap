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
                if profile.reviewCount > 0 {
                    Label(profile.averageRating.formatted(.number.precision(.fractionLength(1))), systemImage: "star")
                }
                NavigationLink("Edit profile") { EditProfileView(state: state, profile: profile) }
                NavigationLink {
                    WalletView(state: state)
                } label: {
                    Label("\(profile.credits) credits", systemImage: "circle.hexagongrid.fill")
                }
                .accessibilityLabel("Wallet, \(profile.credits) credits")
            }
            SkillProfileSection(title: "Skills I teach", entries: taught, state: state)
            SkillProfileSection(title: "Skills I want to learn", entries: wanted, state: state)
            let memberships = state.groups.filter { state.joinedGroupIDs.contains($0.id) }
            if !memberships.isEmpty {
                Section("My groups") {
                    ForEach(memberships) { group in CatalogGroupLink(state: state, group: group) }
                }
            }
            Section("Reviews") { ReviewList(state: state, personID: profile.id) }
            let hosted = state.events.filter { $0.hostID == profile.id }
            if !hosted.isEmpty {
                Section("Hosted events") {
                    ForEach(hosted) { event in CatalogEventLink(state: state, event: event) }
                }
            }
            NavigationLink("Settings") { SettingsView(state: state) }
        }
        .navigationTitle("Profile")
    }

    private var taught: [UserSkill] {
        state.onboardingPreferences.teaches.sorted { $0.key < $1.key }.map {
            UserSkill(skillID: $0.key, type: .teach, level: $0.value)
        }
    }

    private var wanted: [UserSkill] {
        state.learnedSkillIDs.sorted().map { UserSkill(skillID: $0, type: .learn, level: .beginner) }
    }
}
