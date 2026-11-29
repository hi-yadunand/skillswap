import MapKit
import SwiftUI

struct EventPreview: View {
    let state: AppState
    let initialEvent: Event
    @Environment(\.dismiss) private var dismiss
    @State private var showsReport = false
    @State private var confirmsBlock = false
    @State private var attendees: [Participant] = []
    @State private var showsAttendees = false
    @State private var showsCalendar = false
    @State private var confirmsCancellation = false

    private var event: Event { state.events.first { $0.id == initialEvent.id } ?? initialEvent }
    private var rsvp: Rsvp? { state.rsvp(for: event.id) }
    private var isHost: Bool { event.hostID == state.profile?.id }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                CoverView(url: event.coverURL, category: state.category(for: event), localPhoto: state.demoCovers[event.id])
                EventDateLabel(date: event.startsAt)
                Text(event.title).font(Theme.Typography.screenTitle).foregroundStyle(Theme.Colors.brandDeep)
                hostDetails
                if let group = state.groups.first(where: { $0.id == event.groupID }) {
                    CatalogGroupLink(state: state, group: group)
                }
                Label("\(event.durationMinutes) minutes", systemImage: "clock")
                location
                attendeeRow
                if (isHost || rsvp != nil) && !state.blockedIDs.contains(event.hostID) {
                    NavigationLink {
                        ChatThreadView(state: state, thread: ChatThread(kind: .event, subjectID: event.id, title: event.title))
                    } label: {
                        Label("Event chat", systemImage: "bubble.left.and.bubble.right")
                    }
                }
                if event.status == .completed && rsvp?.status == .attended {
                    NavigationLink("Rate event") { RateEventView(state: state, eventID: event.id) }
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("About").font(Theme.Typography.sectionTitle).foregroundStyle(Theme.Colors.brandDeep)
                    Text(event.description).font(Theme.Typography.body)
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text("Host reviews").font(Theme.Typography.sectionTitle).foregroundStyle(Theme.Colors.brandDeep)
                    ReviewList(state: state, personID: event.hostID)
                }
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                if event.mode == .inPerson {
                    Label("Meet in a public place and tell a friend.", systemImage: "shield")
                        .font(Theme.Typography.meta)
                        .foregroundStyle(Theme.Colors.brandDeep)
                        .padding(Theme.Spacing.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.Colors.surface)
                }
                StickyRsvpBar(event: event, status: rsvp, isHost: isHost, balance: state.profile?.credits ?? 0, isBusy: state.isBusy) {
                    if rsvp != nil {
                        confirmsCancellation = true
                    } else {
                        Task { await state.changeRSVP(for: event, attending: true) }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: "\(event.title) · \(DateLine.format(event.startsAt)) · \(event.locationLabel)")
                Button("Add to calendar", systemImage: "calendar.badge.plus") { showsCalendar = true }
                Menu("Event actions", systemImage: "ellipsis.circle") {
                    Button("Report event", systemImage: "flag") { showsReport = true }
                    if !isHost {
                        Button("Block host", systemImage: "hand.raised", role: .destructive) { confirmsBlock = true }
                    }
                }
            }
        }
        .confirmationDialog("Cancel your RSVP?", isPresented: $confirmsCancellation, titleVisibility: .visible) {
            Button("Cancel RSVP", role: .destructive) {
                Task { await state.changeRSVP(for: event, attending: false) }
            }
        }
        .confirmationDialog("Block this host?", isPresented: $confirmsBlock, titleVisibility: .visible) {
            Button("Block host", role: .destructive) {
                Task { if await state.changeBlock(for: event.hostID, blocked: true) { dismiss() } }
            }
        }
        .sheet(isPresented: $showsReport) { ReportView(state: state, subject: .event(event.id)) }
        .sheet(isPresented: $showsCalendar) { CalendarSheet(event: event) }
        .sheet(isPresented: $showsAttendees) { ParticipantsSheet(title: "Attendees", participants: attendees) }
        .task(id: rsvp?.status) {
            attendees = isHost || rsvp != nil ? (await state.loadAttendees(eventID: event.id) ?? []) : []
        }
    }

    @ViewBuilder
    private var hostDetails: some View {
        if let host = state.person(event.hostID) {
            NavigationLink {
                PublicProfileView(state: state, profile: host)
            } label: {
                HStack(spacing: Theme.Spacing.m) {
                    AvatarView(name: host.name, url: host.photoURL)
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Label(host.name, systemImage: host.isVerified ? "checkmark.seal.fill" : "person")
                            .font(Theme.Typography.cardTitle)
                        if host.reviewCount > 0 {
                            Label(host.averageRating.formatted(.number.precision(.fractionLength(1))), systemImage: "star")
                                .font(Theme.Typography.meta)
                        }
                    }
                }
            }
        } else if isHost {
            Label("Hosted by you", systemImage: "person")
                .font(Theme.Typography.cardTitle)
        }
    }

    @ViewBuilder
    private var location: some View {
        if event.mode == .online {
            if (isHost || rsvp?.status == .going), let link = event.meetingLink {
                Link(destination: link) { Label("Open Jitsi meeting", systemImage: "video") }
            } else {
                Label("Online via Jitsi", systemImage: "video")
            }
        } else {
            Label(event.locationLabel, systemImage: "mappin")
            if let address = event.address, address != event.locationLabel {
                Text(address).font(Theme.Typography.meta)
            }
            if let lat = event.lat, let lng = event.lng {
                let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: coordinate, latitudinalMeters: 1_000, longitudinalMeters: 1_000
                )), interactionModes: []) {
                    Marker(event.locationLabel, coordinate: coordinate)
                }
                .frame(height: Theme.Size.map)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.image))
                .accessibilityLabel("Map of \(event.locationLabel)")
            }
        }
    }

    private var attendanceLabel: String {
        "\(event.attendeeCount) \(event.status == .completed ? "attended" : "going")"
    }

    @ViewBuilder
    private var attendeeRow: some View {
        if isHost || rsvp != nil {
            Button {
                showsAttendees = true
            } label: {
                HStack(spacing: Theme.Spacing.m) {
                    AttendeeStack(people: attendees)
                    Text(attendanceLabel)
                }
                .frame(minHeight: Theme.Size.control)
            }
            .accessibilityLabel("View \(event.attendeeCount) attendees")
        } else {
            Label(attendanceLabel, systemImage: "person.2")
        }
    }
}
