import SwiftUI

struct CatalogEventLink: View {
    let state: AppState
    let event: Event
    var compact = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            eventLink
            if !compact {
                ShareLink(item: "\(event.title) · \(DateLine.format(event.startsAt)) · \(event.locationLabel)") {
                    Label("Share \(event.title)", systemImage: "square.and.arrow.up")
                        .labelStyle(.iconOnly)
                        .foregroundStyle(Theme.Colors.brandDeep)
                        .frame(width: Theme.Size.control, height: Theme.Size.control)
                        .background(Theme.Colors.background, in: Circle())
                }
                .padding(Theme.Spacing.l)
            }
        }
    }

    private var eventLink: some View {
        let category = state.category(for: event)
        return NavigationLink {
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
