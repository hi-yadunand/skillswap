import SwiftUI

struct SessionDetailView: View {
    let state: AppState
    let initialSession: LearningSession
    @State private var confirmsCancellation = false
    @State private var confirmsCompletion = false

    private var session: LearningSession { state.sessions.first { $0.id == initialSession.id } ?? initialSession }
    private var isTeacher: Bool { session.teacherID == state.profile?.id }

    var body: some View {
        List {
            Section {
                EventDateLabel(date: session.scheduledAt)
                LabeledContent("Status", value: session.status.label)
                LabeledContent("Format", value: session.mode.label)
                LabeledContent("Duration", value: "\(session.durationMinutes) minutes")
                LabeledContent("Cost", value: session.cost == 1 ? "1 credit" : "\(session.cost) credits")
            }
            if session.mode == .inPerson {
                Label("Meet in a public place and tell a friend.", systemImage: "shield")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.brandDeep)
                Text("Agree on a public meeting place in the session chat.")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            if let thread = state.sessionChatThreads.first(where: { $0.subjectID == session.id }) {
                if session.status == .accepted, let url = session.meetingLink {
                    Link("Join Jitsi meeting", destination: url)
                }
                NavigationLink("Session chat") { ChatThreadView(state: state, thread: thread) }
            }
            actions
        }
        .navigationTitle(state.sessionTitle(session))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Cancel this session?", isPresented: $confirmsCancellation, titleVisibility: .visible) {
            Button("Cancel session", role: .destructive) { update(.cancel) }
        }
        .confirmationDialog("Complete this session?", isPresented: $confirmsCompletion, titleVisibility: .visible) {
            Button("Complete and settle credits") { update(.complete) }
        }
        .refreshable { await state.refreshCatalog() }
    }

    @ViewBuilder
    private var actions: some View {
        if session.status == .requested && isTeacher && session.scheduledAt > .now {
            Button("Accept request") { update(.accept) }.disabled(state.isBusy)
            Button("Decline request", role: .destructive) { update(.decline) }.disabled(state.isBusy)
        }
        if session.status == .requested || (session.status == .accepted && session.scheduledAt > .now) {
            Button("Cancel session", role: .destructive) { confirmsCancellation = true }.disabled(state.isBusy)
        }
        if session.status == .accepted && isTeacher && session.endsAt <= .now {
            Button("Mark as completed") { confirmsCompletion = true }.disabled(state.isBusy)
        }
        if session.status == .completed {
            NavigationLink("Rate session") { RateReviewView(state: state, target: .session(session.id)) }
        }
    }

    private func update(_ action: SessionAction) {
        Task { await state.updateSession(session.id, action: action) }
    }
}
