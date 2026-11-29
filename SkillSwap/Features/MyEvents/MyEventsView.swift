import SwiftUI

struct MyEventsView: View {
    let state: AppState
    @State private var selection = Segment.going

    private enum Segment: String, CaseIterable {
        case going = "Going", hosting = "Hosting", past = "Past"
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Picker("My events", selection: $selection) {
                    ForEach(Segment.allCases, id: \.self) { segment in
                        Text(segment.rawValue).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                if events.isEmpty {
                    EmptyState(title: "No events yet", message: "Your events will appear here.", icon: "calendar")
                }
                ForEach(events) { event in
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        if let position = state.rsvp(for: event.id)?.position {
                            Label("Waitlist position \(position)", systemImage: "list.number")
                                .font(Theme.Typography.meta)
                                .foregroundStyle(Theme.Colors.warning)
                        }
                        CatalogEventLink(state: state, event: event)
                    }
                }
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .refreshable { await state.refreshCatalog() }
        .navigationTitle("My Events")
    }

    private var events: [Event] {
        switch selection {
        case .going:
            state.futureEvents.filter { state.rsvp(for: $0.id) != nil }
        case .hosting:
            state.events.filter { $0.hostID == state.profile?.id && $0.status == .scheduled }
        case .past:
            state.events.filter {
                ($0.startsAt <= .now || $0.status != .scheduled)
                    && ($0.hostID == state.profile?.id || state.rsvp(for: $0.id) != nil)
            }.sorted { $0.startsAt > $1.startsAt }
        }
    }
}
