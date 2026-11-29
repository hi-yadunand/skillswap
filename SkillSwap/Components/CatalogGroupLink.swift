import SwiftUI

struct CatalogGroupLink: View {
    let state: AppState
    let group: Group

    var body: some View {
        let events = state.futureEvents.filter { $0.groupID == group.id }
        NavigationLink {
            GroupPreview(group: group, events: state.events.filter { $0.groupID == group.id })
        } label: {
            GroupCard(group: group, nextEvent: events.first, isJoined: state.joinedGroupIDs.contains(group.id))
        }
        .buttonStyle(.plain)
    }
}
