import SwiftUI

struct CatalogView: View {
    let state: AppState
    let profile: Profile
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = Tab.home
    @State private var exploreSegment = ExploreView.Segment.events

    private enum Tab { case home, explore, events, chat, profile }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                HomeView(state: state, profile: profile) { segment in
                    exploreSegment = segment
                    tab = .explore
                }
            }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(Tab.home)

            NavigationStack {
                ExploreView(state: state, segment: $exploreSegment)
            }
            .tabItem { Label("Explore", systemImage: "magnifyingglass") }
            .tag(Tab.explore)

            NavigationStack {
                MyEventsView(state: state)
            }
            .tabItem { Label("My Events", systemImage: "calendar") }
            .tag(Tab.events)

            NavigationStack {
                EmptyState(title: "No conversations yet", message: "Group and event conversations appear here.", icon: "bubble.left.and.bubble.right")
                    .navigationTitle("Chat")
            }
            .tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
            .tag(Tab.chat)

            NavigationStack {
                ProfileView(state: state, profile: profile)
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            .tag(Tab.profile)
        }
        .task { await state.loadSkills() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await state.refreshCatalog() } }
        }
    }
}
