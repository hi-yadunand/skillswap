import SwiftUI

struct CatalogEventLink: View {
    let state: AppState
    let event: Event
    var compact = false

    var body: some View {
        let category = state.category(for: event)
        NavigationLink {
            EventPreview(event: event, category: category)
        } label: {
            if compact {
                EventCardCompact(event: event, category: category)
            } else {
                EventCard(
                    event: event, category: category,
                    organizer: state.groups.first { $0.id == event.groupID }?.name ?? state.person(event.hostID)?.name
                )
            }
        }
        .buttonStyle(.plain)
    }
}
