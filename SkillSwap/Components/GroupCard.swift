import SwiftUI

struct GroupCard: View {
    let group: Group
    let nextEvent: Event?
    let isJoined: Bool

    var coverData: Data?

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.m) {
            CoverView(url: group.coverURL, category: group.category, aspectRatio: 1, localPhoto: coverData)
                .frame(width: Theme.Size.groupCover)
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(group.name)
                    .font(Theme.Typography.cardTitle)
                    .foregroundStyle(Theme.Colors.brandDeep)
                Text("\(group.memberCount) members · \(group.city)")
                if let nextEvent { Text(nextEvent.title) }
                if isJoined { Label("Joined", systemImage: "checkmark") }
            }
            .font(Theme.Typography.meta)
            .foregroundStyle(Theme.Colors.textSecondary)
            Spacer(minLength: 0)
        }
        .frame(minHeight: Theme.Size.control)
        .accessibilityElement(children: .combine)
    }
}
