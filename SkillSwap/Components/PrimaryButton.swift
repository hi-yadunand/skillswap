import SwiftUI

struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.Typography.cardTitle)
                .foregroundStyle(Theme.Colors.onPrimary)
                .frame(maxWidth: .infinity, minHeight: Theme.Size.button)
                .padding(.horizontal, Theme.Spacing.l)
                .background(Theme.Colors.brandPrimary, in: RoundedRectangle(cornerRadius: Theme.Radius.button))
        }
        .buttonStyle(.plain)
    }
}
