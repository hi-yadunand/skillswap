import SwiftUI

struct AttendeeStack: View {
    let people: [Participant]
    var anonymousCount = 0

    var body: some View {
        HStack(spacing: -Theme.Spacing.s) {
            if people.isEmpty {
                ForEach(0..<min(anonymousCount, 3), id: \.self) { _ in
                    Image(systemName: "person.fill")
                        .font(Theme.Typography.date)
                        .foregroundStyle(Theme.Colors.brandDeep)
                        .frame(width: Theme.Size.stackAvatar, height: Theme.Size.stackAvatar)
                        .background(Theme.Colors.surface, in: Circle())
                        .overlay { Circle().strokeBorder(Theme.Colors.background, lineWidth: Theme.Size.avatarRing) }
                }
            }
            ForEach(people.prefix(5)) { person in
                AvatarView(name: person.name, url: person.photoURL, size: Theme.Size.stackAvatar)
                    .overlay {
                        Circle().strokeBorder(Theme.Colors.background, lineWidth: Theme.Size.avatarRing)
                    }
            }
            if people.count > 5 {
                Text("+\(people.count - 5)")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .padding(.leading, Theme.Spacing.m)
            }
        }
        .accessibilityHidden(true)
    }
}
