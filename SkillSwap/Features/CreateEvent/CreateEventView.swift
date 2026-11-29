import SwiftUI

struct CreateEventView: View {
    let state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var errorSheetID = UUID()
    @State private var draft = EventDraft()
    @State private var showingPreview = false
    @State private var isLocating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Event details") {
                    TextField("Title", text: $draft.title)
                    TextField("Description", text: $draft.description, axis: .vertical)
                    Picker("Skill", selection: $draft.skillID) {
                        Text("Choose a skill").tag(nil as Int?)
                        ForEach(state.skills) { skill in Text(skill.name).tag(Optional(skill.id)) }
                    }
                    Picker("Group", selection: $draft.groupID) {
                        Text("Standalone event").tag(nil as UUID?)
                        ForEach(state.groups.filter { $0.createdBy == state.profile?.id }) { group in
                            Text(group.name).tag(Optional(group.id))
                        }
                    }
                    PhotoPickerRow(photo: $draft.photo, state: state)
                }
                Section("Time and place") {
                    DatePicker("Starts", selection: $draft.startsAt, in: Date.now...)
                    Stepper("\(draft.durationMinutes) minutes", value: $draft.durationMinutes, in: 15...720, step: 15)
                    Picker("Format", selection: $draft.mode) {
                        ForEach(Event.Mode.allCases) { mode in Text(mode.label).tag(mode) }
                    }
                    if draft.mode == .inPerson { venueFields }
                }
                Section("Attendance") {
                    Stepper("Capacity \(draft.capacity)", value: $draft.capacity, in: 2...100)
                    Stepper(
                        draft.creditCost == 1 ? "1 credit" : "\(draft.creditCost) credits",
                        value: $draft.creditCost, in: 1...3
                    )
                }
                Button("Preview event") { showingPreview = true }.disabled(!draft.isValid || state.isBusy)
            }
            .navigationTitle("Create event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .navigationDestination(isPresented: $showingPreview) { preview }
            .task { await state.loadSkills() }
        }
        .modifier(AppErrorAlert(state: state, sheetID: errorSheetID))
    }

    private var venueFields: some View {
        SwiftUI.Group {
            TextField("Venue name", text: $draft.venue)
            TextField("Address", text: $draft.address)
                .textContentType(.fullStreetAddress)
                .onChange(of: draft.address) { _, _ in draft.coordinate = nil }
            if state.isDemo {
                Text("Demo addresses include Cubbon Park, Jayanagar, and Koramangala.")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            Button(draft.coordinate == nil ? "Find address" : "Address pinned", systemImage: "mappin") {
                Task { await locate() }
            }
            .disabled(draft.address.trimmed.isEmpty || isLocating)
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let profile = state.profile, let event = draft.event(id: draft.id, hostID: profile.id) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    EventCard(
                        event: event, category: state.category(for: event),
                        organizer: profile.name, coverData: draft.photo
                    )
                    Text(event.description).font(Theme.Typography.body)
                    PrimaryButton(title: "Publish event") {
                        Task { if await state.publishEvent(draft) { dismiss() } }
                    }
                    .disabled(!draft.isValid || state.isBusy)
                }
                .padding(Theme.Spacing.l)
            }
            .navigationTitle("Preview event")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func locate() async {
        let address = draft.address
        let service: any GeocodingService = state.isDemo ? MockGeocodingService() : SystemGeocodingService()
        isLocating = true
        defer { isLocating = false }
        do {
            let coordinate = try await service.coordinate(for: address)
            guard draft.address == address else { return }
            guard let coordinate else { throw AppError.unavailable("Couldn’t find this address.") }
            draft.coordinate = coordinate
        } catch is CancellationError {
            return
        } catch {
            state.presentedError = .operationFailed("Couldn’t find this address. Check the street and city and try again.")
        }
    }
}
