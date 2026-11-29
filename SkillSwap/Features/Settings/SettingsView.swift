import SwiftUI

struct SettingsView: View {
    let state: AppState
    @AppStorage(SystemNotificationService.preferenceKey) private var eventReminders = true
    @State private var hasDeletionRequest = false
    @State private var confirmsDeletion = false

    var body: some View {
        List {
            Section("Preferences") {
                Toggle("Event reminders", isOn: $eventReminders)
                    .onChange(of: eventReminders) { _, enabled in
                        Task { await state.changeReminders(enabled: enabled) }
                    }
                NavigationLink("Blocked people") { BlockedPeopleView(state: state) }
            }
            Section("Account") {
                if hasDeletionRequest {
                    Label("Account deletion requested", systemImage: "checkmark.circle")
                } else {
                    Button("Request account deletion", role: .destructive) { confirmsDeletion = true }
                }
                Button(state.isDemo ? "Exit Demo mode" : "Log out") {
                    Task { await state.signOut() }
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .task { hasDeletionRequest = await state.deletionRequested() }
        .confirmationDialog("Request account deletion?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("Request deletion", role: .destructive) {
                Task { hasDeletionRequest = await state.requestAccountDeletion() }
            }
        } message: {
            Text(state.isDemo ? "The demo records a sample request." : "Your request will be recorded for the SkillSwap team.")
        }
    }
}
