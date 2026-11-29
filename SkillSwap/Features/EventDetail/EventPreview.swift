import SwiftUI

struct EventPreview: View {
    let event: Event
    let category: SkillCategory

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                CoverView(url: event.coverURL, category: category)
                EventDateLabel(date: event.startsAt)
                Text(event.title)
                    .font(Theme.Typography.screenTitle)
                    .foregroundStyle(Theme.Colors.brandDeep)
                Label(event.locationLabel, systemImage: event.mode == .online ? "video" : "mappin")
                if event.mode == .inPerson {
                    Label("Meet in a public place and tell a friend.", systemImage: "shield")
                        .foregroundStyle(Theme.Colors.brandDeep)
                }
                Text(event.description).font(Theme.Typography.body)
                Text("\(event.spotsLabel) · \(event.creditLabel)")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
    }
}
