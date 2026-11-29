import SwiftUI

struct MyEventsView: View {
    let state: AppState
    @State private var selection = Segment.going
    @State private var creatingEvent = false
    @State private var creatingGroup = false
    @State private var eventToCancel: Event?

    private enum Segment: String, CaseIterable {
        case going = "Going", hosting = "Hosting", past = "Past", sessions = "1:1"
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
                if selection == .sessions {
                    if state.sessions.isEmpty {
                        EmptyState(title: "No sessions yet", message: "Request a 1:1 from someone’s profile.", icon: "person.crop.circle")
                    }
                    ForEach(state.sessions) { session in SessionRow(state: state, session: session) }
                } else if events.isEmpty {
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
                        if selection == .hosting {
                            if event.startsAt <= .now {
                                NavigationLink("Mark as completed") { HostCheckInView(event: event, state: state) }
                                    .buttonStyle(.bordered)
                            } else {
                                Button("Cancel event", role: .destructive) { eventToCancel = event }
                                    .frame(minHeight: Theme.Size.control)
                            }
                        } else if event.status == .cancelled {
                            Label("Event cancelled", systemImage: "xmark.circle")
                                .font(Theme.Typography.meta)
                                .foregroundStyle(Theme.Colors.danger)
                        }
                    }
                }
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .refreshable { await state.refreshCatalog() }
        .navigationTitle("My Events")
        .toolbar {
            Menu("Create", systemImage: "plus") {
                Button("Create event", systemImage: "calendar.badge.plus") { creatingEvent = true }
                Button("Create group", systemImage: "person.2") { creatingGroup = true }
            }
        }
        .sheet(isPresented: $creatingEvent) { CreateEventView(state: state) }
        .sheet(isPresented: $creatingGroup) { CreateGroupView(state: state) }
        .confirmationDialog("Cancel this event?", isPresented: Binding(
            get: { eventToCancel != nil }, set: { if !$0 { eventToCancel = nil } }
        ), titleVisibility: .visible, presenting: eventToCancel) { event in
            Button("Cancel event", role: .destructive) {
                Task { await state.cancelEvent(id: event.id) }
            }
        }
    }

    private var events: [Event] {
        switch selection {
        case .going:
            state.futureEvents.filter { state.rsvp(for: $0.id) != nil }
        case .hosting:
            state.events.filter { $0.hostID == state.profile?.id && $0.status == .scheduled }
        case .sessions:
            []
        case .past:
            state.events.filter { event in
                let participated = state.rsvps.contains {
                    $0.eventID == event.id && ($0.isActive || event.status == .cancelled)
                }
                return (event.startsAt <= .now || event.status != .scheduled)
                    && (event.hostID == state.profile?.id || participated)
            }.sorted { $0.startsAt > $1.startsAt }
        }
    }
}
