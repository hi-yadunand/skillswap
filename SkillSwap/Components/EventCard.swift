import SwiftUI

struct EventCard: View {
    let event: Event
    let category: SkillCategory
    let organizer: String?

    var coverData: Data?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            CoverView(url: event.coverURL, category: category, localPhoto: coverData)
                .overlay(alignment: .topTrailing) {
                    Text(event.creditLabel)
                        .font(Theme.Typography.meta)
                        .padding(Theme.Spacing.s)
                        .background(Theme.Colors.background, in: Capsule())
                        .padding(Theme.Spacing.s)
                }
            EventDateLabel(date: event.startsAt)
            Text(event.title)
                .font(Theme.Typography.cardTitle)
                .foregroundStyle(Theme.Colors.textPrimary)
                .lineLimit(2)
            if let organizer {
                Text(organizer).foregroundStyle(Theme.Colors.brandDeep)
            }
            Label(event.locationLabel, systemImage: event.mode == .online ? "video" : "mappin")
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
                Text("\(event.attendeeCount) going")
                Spacer()
                Text(event.spotsLabel)
                    .foregroundStyle(event.spotsLeft <= 3 ? Theme.Colors.warning : Theme.Colors.textSecondary)
            }
        }
        .font(Theme.Typography.meta)
        .foregroundStyle(Theme.Colors.textSecondary)
        .padding(Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Theme.Colors.separator, lineWidth: Theme.Size.border)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(event.title), \(DateLine.format(event.startsAt)), \(event.locationLabel), "
                + "\(event.attendeeCount) going, \(event.spotsLabel), \(event.creditLabel)"
        )
    }
}
