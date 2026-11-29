import SwiftUI

struct GroupPreview: View {
    let group: Group
    let events: [Event]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                CoverView(url: group.coverURL, category: group.category)
                Text(group.name).font(Theme.Typography.screenTitle).foregroundStyle(Theme.Colors.brandDeep)
                Text("\(group.memberCount) members · \(group.city)")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
                Text(group.description).font(Theme.Typography.body)
                ForEach(events) { event in
                    NavigationLink {
                        EventPreview(event: event, category: group.category)
                    } label: {
                        EventCard(event: event, category: group.category, organizer: nil)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
    }
}
