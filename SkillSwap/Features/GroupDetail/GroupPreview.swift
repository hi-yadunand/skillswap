import SwiftUI

struct GroupPreview: View {
    let state: AppState
    let initialGroup: Group
    @State private var members: [Participant] = []
    @State private var showsMembers = false
    @State private var showsReport = false
    @State private var confirmsLeave = false

    private var group: Group { state.groups.first { $0.id == initialGroup.id } ?? initialGroup }
    private var isJoined: Bool { state.joinedGroupIDs.contains(group.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                CoverView(url: group.coverURL, category: group.category, localPhoto: state.demoCovers[group.id])
                Text(group.name).font(Theme.Typography.screenTitle).foregroundStyle(Theme.Colors.brandDeep)
                Text("\(group.memberCount) members · \(group.city)")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
                if let organizer = state.person(group.createdBy) {
                    NavigationLink {
                        PublicProfileView(state: state, profile: organizer)
                    } label: {
                        Label("Organized by \(organizer.name)", systemImage: "person")
                    }
                } else if group.createdBy == state.profile?.id {
                    Label("Organized by you", systemImage: "person")
                }
                PrimaryButton(title: isJoined ? "Joined" : "Join group") {
                    if isJoined {
                        confirmsLeave = true
                    } else {
                        Task { await state.changeMembership(groupID: group.id, joined: true) }
                    }
                }
                .disabled(state.isBusy || group.createdBy == state.profile?.id)
                sectionTitle("About")
                Text(group.description).font(Theme.Typography.body)
                eventSection("Upcoming events", events: upcoming)
                eventSection("Past events", events: past)
                if isJoined && !state.blockedIDs.contains(group.createdBy) {
                    NavigationLink {
                        ChatThreadView(state: state, thread: ChatThread(kind: .group, subjectID: group.id, title: group.name))
                    } label: {
                        Label("Group chat", systemImage: "bubble.left.and.bubble.right")
                    }
                    Button {
                        showsMembers = true
                    } label: {
                        HStack(spacing: Theme.Spacing.m) {
                            AttendeeStack(people: members)
                            Text("Members")
                        }
                        .frame(minHeight: Theme.Size.control)
                    }
                }
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Report group", systemImage: "flag") { showsReport = true }
        }
        .sheet(isPresented: $showsReport) { ReportView(state: state, subject: .group(group.id)) }
        .task(id: isJoined) { members = isJoined ? await state.loadGroupMembers(groupID: group.id) : [] }
        .sheet(isPresented: $showsMembers) { ParticipantsSheet(title: "Group members", participants: members) }
        .confirmationDialog("Leave this group?", isPresented: $confirmsLeave, titleVisibility: .visible) {
            Button("Leave group", role: .destructive) {
                Task { await state.changeMembership(groupID: group.id, joined: false) }
            }
        }
    }

    private var upcoming: [Event] { state.futureEvents.filter { $0.groupID == group.id } }

    private var past: [Event] {
        state.events.filter { $0.groupID == group.id && ($0.startsAt <= .now || $0.status == .completed) }
            .sorted { $0.startsAt > $1.startsAt }
    }

    @ViewBuilder
    private func eventSection(_ title: String, events: [Event]) -> some View {
        sectionTitle(title)
        if events.isEmpty {
            Text("No events to show.").font(Theme.Typography.meta).foregroundStyle(Theme.Colors.textSecondary)
        } else {
            ForEach(events) { event in CatalogEventLink(state: state, event: event) }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(Theme.Typography.sectionTitle).foregroundStyle(Theme.Colors.brandDeep)
            .accessibilityAddTraits(.isHeader)
    }
}
