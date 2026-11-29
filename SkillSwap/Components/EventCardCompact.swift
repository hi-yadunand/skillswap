import SwiftUI

struct EventCardCompact: View {
    let event: Event
    let category: SkillCategory

    var coverData: Data?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            CoverView(url: event.coverURL, category: category, aspectRatio: Theme.Size.compactCoverRatio, localPhoto: coverData)
            EventDateLabel(date: event.startsAt)
            Text(event.title)
                .font(Theme.Typography.cardTitle)
                .foregroundStyle(Theme.Colors.textPrimary)
                .lineLimit(2)
            Text(event.locationLabel)
                .font(Theme.Typography.meta)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .frame(width: Theme.Size.compactCardWidth, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
