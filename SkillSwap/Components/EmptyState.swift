import SwiftUI

struct EmptyState: View {
    let title: String
    let message: String
    let icon: String

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: icon)
                .font(Theme.Typography.sectionTitle)
                .foregroundStyle(Theme.Colors.brandDeep)
        } description: {
            Text(message)
                .font(Theme.Typography.meta)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
    }
}
