import SwiftUI

struct PrimaryButton: View {
    enum Kind { case primary, secondary }

    let title: String
    var kind = Kind.primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            let shape = RoundedRectangle(cornerRadius: Theme.Radius.button)
            Text(title)
                .font(Theme.Typography.cardTitle)
                .multilineTextAlignment(.center)
                .foregroundStyle(kind == .primary ? Theme.Colors.onPrimary : Theme.Colors.brandPrimary)
                .frame(maxWidth: .infinity, minHeight: Theme.Size.button)
                .padding(.horizontal, Theme.Spacing.l)
                .background(kind == .primary ? Theme.Colors.brandPrimary : Theme.Colors.background, in: shape)
                .overlay {
                    if kind == .secondary { shape.strokeBorder(Theme.Colors.brandPrimary, lineWidth: Theme.Size.border) }
                }
        }
        .buttonStyle(.plain)
    }
}
