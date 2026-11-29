import SwiftUI

struct HomeView: View {
    let state: AppState
    let profile: Profile
    let explore: (ExploreView.Segment) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                        greeting
                        Spacer()
                        credits
                    }
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        greeting
                        credits
                    }
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    sectionHeader("Events near you", segment: .events)
                    if nearby.isEmpty {
                        if state.isBusy {
                            LoadingView()
                        } else {
                            Text("Check Explore for more events.").foregroundStyle(Theme.Colors.textSecondary)
                        }
                    }
                    ForEach(nearby.prefix(3)) { event in CatalogEventLink(state: state, event: event) }
                }
                if let skill = matchingSkill {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        sectionHeader("Because you want to learn \(skill.name)", segment: .events)
                        ScrollView(.horizontal) {
                            HStack(alignment: .top, spacing: Theme.Spacing.m) {
                                ForEach(state.recommendedEvents.filter { $0.skillID == skill.id }) { event in
                                    CatalogEventLink(state: state, event: event, compact: true)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                if !state.recommendedGroups.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        sectionHeader("Groups you may like", segment: .groups)
                        ForEach(state.recommendedGroups.prefix(4)) { group in
                            CatalogGroupLink(state: state, group: group)
                        }
                    }
                }
                if !state.pendingTeachingRequests.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text("Pending 1:1 requests")
                            .font(Theme.Typography.sectionTitle)
                            .foregroundStyle(Theme.Colors.brandDeep)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(state.pendingTeachingRequests.prefix(3)) { session in
                            SessionRow(state: state, session: session)
                        }
                    }
                }
                if !upcomingEvents.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        sectionHeader("Your upcoming events", segment: .events)
                        ForEach(upcomingEvents.prefix(3)) { event in CatalogEventLink(state: state, event: event) }
                    }
                }
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .navigationTitle("Home")
        .refreshable { await state.refreshCatalog() }
    }

    private var greeting: some View {
        Text("Hi, \(profile.name.split(separator: " ").first.map(String.init) ?? "there")")
            .font(Theme.Typography.screenTitle)
            .foregroundStyle(Theme.Colors.brandDeep)
            .accessibilityAddTraits(.isHeader)
    }

    private var credits: some View {
        NavigationLink {
            WalletView(state: state)
        } label: {
            Label("\(profile.credits) credits", systemImage: "circle.hexagongrid.fill")
                .foregroundStyle(Theme.Colors.textPrimary)
        }
        .font(Theme.Typography.meta)
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.vertical, Theme.Spacing.s)
        .background(Theme.Colors.surface, in: Capsule())
        .accessibilityLabel("Wallet, \(profile.credits) credits")
    }

    private var nearby: [Event] {
        state.futureEvents.filter {
            !state.blockedIDs.contains($0.hostID)
                && ($0.mode == .online || state.city(for: $0)?.caseInsensitiveCompare(profile.city) == .orderedSame)
        }
    }

    private var upcomingEvents: [Event] {
        state.futureEvents.filter { state.rsvp(for: $0.id)?.status == .going }
    }

    private var matchingSkill: Skill? {
        let id = state.recommendedEvents.first { state.learnedSkillIDs.contains($0.skillID) }?.skillID
        return state.skills.first { $0.id == id }
    }

    private func sectionHeader(_ title: String, segment: ExploreView.Segment) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
            Text(title)
                .font(Theme.Typography.sectionTitle)
                .foregroundStyle(Theme.Colors.brandDeep)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button("See all") { explore(segment) }
                .font(Theme.Typography.meta)
                .frame(minHeight: Theme.Size.control)
                .accessibilityLabel("See all \(title.lowercased())")
        }
    }
}
