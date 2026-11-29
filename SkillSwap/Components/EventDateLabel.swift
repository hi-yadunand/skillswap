import SwiftUI

struct EventDateLabel: View {
    let date: Date

    var body: some View {
        Text(DateLine.format(date))
            .font(Theme.Typography.date)
            .tracking(Theme.Typography.dateTracking)
            .foregroundStyle(Theme.Colors.brandPrimary)
    }
}
