import SwiftUI

struct PublicProfileView: View {
    let state: AppState
    let profile: PublicProfile
    @Environment(\.dismiss) private var dismiss
    @State private var skills: [UserSkill] = []
    @State private var showsReport = false
    @State private var confirmsBlock = false

    private var person: PublicProfile { state.person(profile.id) ?? profile }

    var body: some View {
        List {
            AvatarView(name: person.name, url: person.photoURL)
            if !person.city.isEmpty { Text(person.city) }
            if !person.bio.isEmpty { Text(person.bio) }
            if person.reviewCount > 0 {
                Label(
                    "\(person.averageRating.formatted(.number.precision(.fractionLength(1)))) from \(person.reviewCount) reviews",
                    systemImage: "star"
                )
            }
            if person.id != state.profile?.id && !state.blockedIDs.contains(person.id) {
                NavigationLink("Request 1:1 session") { SessionRequestView(state: state, teacher: person) }
            }
            SkillProfileSection(title: "Teaches", entries: skills.filter { $0.type == .teach }, state: state)
            SkillProfileSection(title: "Wants to learn", entries: skills.filter { $0.type == .learn }, state: state)
            let groups = state.discoverableGroups.filter { $0.createdBy == person.id }
            if !groups.isEmpty {
                Section("Groups") {
                    ForEach(groups) { group in CatalogGroupLink(state: state, group: group) }
                }
            }
            let events = state.futureEvents.filter { $0.hostID == person.id }
            if !events.isEmpty {
                Section("Hosted events") {
                    ForEach(events) { event in CatalogEventLink(state: state, event: event) }
                }
            }
            Section("Reviews") { ReviewList(state: state, personID: person.id) }
        }
        .task(id: person.id) { skills = await state.publicSkills(for: person.id) }
        .navigationTitle(person.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if person.id != state.profile?.id {
                Menu("Profile actions", systemImage: "ellipsis.circle") {
                    Button("Report", systemImage: "flag") { showsReport = true }
                    Button("Block", systemImage: "hand.raised", role: .destructive) { confirmsBlock = true }
                }
            }
        }
        .sheet(isPresented: $showsReport) { ReportView(state: state, subject: .person(person.id)) }
        .confirmationDialog("Block \(person.name)?", isPresented: $confirmsBlock, titleVisibility: .visible) {
            Button("Block person", role: .destructive) {
                Task { if await state.changeBlock(for: person.id, blocked: true) { dismiss() } }
            }
        }
    }
}
