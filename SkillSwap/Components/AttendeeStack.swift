import SwiftUI

struct AttendeeStack: View {
    let people: [Participant]

    var body: some View {
        HStack(spacing: -Theme.Spacing.s) {
            ForEach(people.prefix(5)) { person in
                AvatarView(name: person.name, url: person.photoURL, size: Theme.Size.stackAvatar)
                    .overlay {
                        Circle().strokeBorder(Theme.Colors.background, lineWidth: Theme.Size.avatarRing)
                    }
            }
        }
        .accessibilityHidden(true)
    }
}
