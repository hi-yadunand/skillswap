import SwiftUI

struct ParticipantsSheet: View {
    let title: String
    let participants: [Participant]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if participants.isEmpty {
                    Text("No members to show yet.")
                }
                ForEach(participants) { person in
                    HStack(spacing: Theme.Spacing.m) {
                        AvatarView(name: person.name, url: person.photoURL)
                        Text(person.name)
                        if let role = person.role {
                            Text(role.capitalized).font(Theme.Typography.meta).foregroundStyle(Theme.Colors.textSecondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
