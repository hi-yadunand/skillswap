import SwiftUI

struct HostCheckInView: View {
    let event: Event
    let state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var attendees: [Participant]?
    @State private var checkedIn: Set<UUID> = []
    @State private var isConfirming = false
    @State private var isLoading = false

    var body: some View {
        List {
            if let attendees {
                if attendees.isEmpty { Text("No attendees are on the list.") }
                ForEach(attendees) { attendee in
                    Toggle(isOn: Binding(
                        get: { checkedIn.contains(attendee.id) },
                        set: { if $0 { checkedIn.insert(attendee.id) } else { checkedIn.remove(attendee.id) } }
                    )) {
                        HStack(spacing: Theme.Spacing.m) {
                            AvatarView(name: attendee.name, url: attendee.photoURL)
                            Text(attendee.name)
                        }
                    }
                }
                Button("Mark as completed") { isConfirming = true }.disabled(state.isBusy)
            } else if isLoading {
                ProgressView().accessibilityLabel("Loading attendees")
            } else {
                Button("Load attendees") { Task { await load() } }
            }
        }
        .navigationTitle("Check in attendees")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .confirmationDialog("Complete this event?", isPresented: $isConfirming, titleVisibility: .visible) {
            Button("Complete and settle credits") {
                Task { if await state.completeEvent(id: event.id, checkedIn: checkedIn) { dismiss() } }
            }
        } message: {
            Text("Credit settlement uses the attendees you’ve checked in.")
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        if let people = await state.loadAttendees(eventID: event.id) {
            attendees = people
            checkedIn = Set(people.map(\.id))
        }
    }
}
