import SwiftUI

struct CatalogEventLink: View {
    let state: AppState
    let event: Event
    var compact = false

    var body: some View {
        let category = state.category(for: event)
        NavigationLink {
            EventPreview(state: state, initialEvent: event)
        } label: {
            if compact {
                EventCardCompact(event: event, category: category, coverData: state.demoCovers[event.id])
            } else {
                EventCard(
                    event: event, category: category,
                    organizer: state.groups.first { $0.id == event.groupID }?.name ?? state.person(event.hostID)?.name,
                    coverData: state.demoCovers[event.id]
                )
            }
        }
        .buttonStyle(.plain)
    }
}
