import SwiftUI

struct EditProfileView: View {
    let state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var draft: OnboardingDraft

    init(state: AppState, profile: Profile) {
        self.state = state
        let previous = state.onboardingPreferences
        _draft = State(initialValue: OnboardingDraft(
            name: profile.name, city: profile.city, bio: profile.bio, teaches: previous.teaches,
            learns: previous.learns, interests: previous.interests, availability: previous.availability
        ))
    }

    var body: some View {
        Form {
            Section("Profile") {
                TextField("Name", text: $draft.name).textContentType(.name)
                TextField("City", text: $draft.city).textContentType(.addressCity)
                TextField("Bio", text: Binding(get: { draft.bio ?? "" }, set: { draft.bio = $0 }), axis: .vertical)
                PhotoPickerRow(photo: $draft.photo, state: state, subject: "profile")
            }
            AvailabilityEditor(windows: $draft.availability)
            Button("Save changes") {
                Task { if await state.finishOnboarding(draft) { dismiss() } }
            }
            .disabled(!draft.isValid || state.isBusy)
        }
        .navigationTitle("Edit profile")
        .navigationBarTitleDisplayMode(.inline)
    }
}
