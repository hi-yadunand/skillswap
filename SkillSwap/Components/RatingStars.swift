import SwiftUI

struct RatingStars: View {
    let rating: Int
    var select: ((Int) -> Void)?

    var body: some View {
        if let select {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(1...5, id: \.self) { value in
                    Button { select(value) } label: {
                        star(value).frame(minWidth: Theme.Size.control, minHeight: Theme.Size.control)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(value == 1 ? "1 star" : "\(value) stars")
                    .accessibilityAddTraits(value == rating ? .isSelected : [])
                }
            }
        } else {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(1...5, id: \.self) { value in star(value) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(rating) out of 5 stars")
        }
    }

    private func star(_ value: Int) -> some View {
        Image(systemName: value <= rating ? "star.fill" : "star")
            .foregroundStyle(Theme.Colors.warning)
    }
}
