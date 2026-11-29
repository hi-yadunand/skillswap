import SwiftUI

struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.Typography.meta)
                .foregroundStyle(isSelected ? Theme.Colors.onPrimary : Theme.Colors.textPrimary)
                .padding(.horizontal, Theme.Spacing.m)
                .frame(minHeight: Theme.Size.chip)
                .background(isSelected ? Theme.Colors.brandPrimary : Theme.Colors.surface, in: Capsule())
                .frame(minHeight: Theme.Size.control)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
