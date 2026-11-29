import SwiftUI

struct CatalogGroupLink: View {
    let state: AppState
    let group: Group

    var body: some View {
        let events = state.futureEvents.filter { $0.groupID == group.id }
        let isJoined = state.joinedGroupIDs.contains(group.id)
        HStack(alignment: .center, spacing: Theme.Spacing.s) {
            NavigationLink {
                GroupPreview(state: state, initialGroup: group)
            } label: {
                GroupCard(group: group, nextEvent: events.first, isJoined: isJoined, coverData: state.demoCovers[group.id])
            }
            .buttonStyle(.plain)
            if !isJoined {
                Button("Join") {
                    Task { await state.changeMembership(groupID: group.id, joined: true) }
                }
                .buttonStyle(.bordered)
                .frame(minHeight: Theme.Size.control)
                .accessibilityLabel("Join \(group.name)")
                .disabled(state.isBusy)
            }
        }
    }
}
