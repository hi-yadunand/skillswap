import SwiftUI

struct SessionRequestView: View {
    let state: AppState
    let teacher: PublicProfile
    @Environment(\.dismiss) private var dismiss
    @State private var options: TeacherOptions?
    @State private var draft = SessionDraft()
    @State private var day = Date.now
    @State private var isLoading = false

    var body: some View {
        Form {
            if let options, !options.skills.isEmpty {
                details(options)
                if options.slots(on: day, duration: draft.durationMinutes).isEmpty {
                    Text("No available times on this day. Choose another date.")
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                cost
                Button("Request session") {
                    Task { if await state.requestSession(draft, teacherID: teacher.id) { dismiss() } }
                }
                .disabled(!canRequest)
            } else if isLoading {
                ProgressView().accessibilityLabel("Loading availability")
            } else if options != nil {
                EmptyState(
                    title: "No teaching skills yet", message: "This member hasn’t listed a skill to teach.",
                    icon: "person.crop.circle"
                )
            } else {
                Button("Load availability") { Task { await load() } }
            }
        }
        .navigationTitle("Request 1:1")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: day) { _, _ in draft.scheduledAt = nil }
        .onChange(of: draft.durationMinutes) { _, _ in draft.scheduledAt = nil }
        .task { await load() }
    }

    private func details(_ options: TeacherOptions) -> some View {
        Section("With \(teacher.name)") {
            Picker("Skill", selection: $draft.skillID) {
                ForEach(options.skills) { skill in Text(skill.name).tag(Optional(skill.id)) }
            }
            Picker("Format", selection: $draft.mode) {
                ForEach(Event.Mode.allCases) { mode in Text(mode.label).tag(mode) }
            }
            Picker("Duration", selection: $draft.durationMinutes) {
                Text("1 hour").tag(60)
                Text("2 hours").tag(120)
                Text("3 hours").tag(180)
            }
            DatePicker("Day", selection: $day, in: Date.now..., displayedComponents: .date)
            Picker("Time", selection: $draft.scheduledAt) {
                Text("Choose a time").tag(nil as Date?)
                ForEach(options.slots(on: day, duration: draft.durationMinutes), id: \.self) { time in
                    Text(DateLine.format(time)).tag(Optional(time))
                }
            }
        }
    }

    private var cost: some View {
        Section("Credits") {
            LabeledContent("Session cost", value: "\(draft.cost ?? 0)")
            LabeledContent("Your balance", value: "\(state.profile?.credits ?? 0)")
            if (state.profile?.credits ?? 0) < (draft.cost ?? 0) {
                Text("You need more credits for this session.").foregroundStyle(Theme.Colors.danger)
            }
        }
    }

    private var canRequest: Bool {
        guard let date = draft.scheduledAt, let cost = draft.cost else { return false }
        return draft.skillID != nil && date > .now && cost <= (state.profile?.credits ?? 0) && !state.isBusy
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        options = await state.teachingOptions(for: teacher.id)
        draft.skillID = options?.skills.first?.id
    }
}
