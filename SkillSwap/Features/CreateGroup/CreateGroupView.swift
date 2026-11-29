import SwiftUI

struct CreateGroupView: View {
    let state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var errorSheetID = UUID()
    @State private var draft = GroupDraft()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $draft.name)
                TextField("Description", text: $draft.description, axis: .vertical)
                Picker("Skill", selection: $draft.skillID) {
                    Text("Choose a skill").tag(nil as Int?)
                    ForEach(state.skills) { skill in Text(skill.name).tag(Optional(skill.id)) }
                }
                TextField("City", text: $draft.city).textContentType(.addressCity)
                Toggle("Online group", isOn: $draft.isOnline)
                PhotoPickerRow(photo: $draft.photo, state: state)
                Button("Publish group") {
                    Task { if await state.publishGroup(draft) { dismiss() } }
                }
                .disabled(!draft.isValid || state.isBusy)
            }
            .navigationTitle("Create group")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .task {
                if draft.city.isEmpty { draft.city = state.profile?.city ?? "" }
                await state.loadSkills()
            }
        }
        .modifier(AppErrorAlert(state: state, sheetID: errorSheetID))
    }
}
