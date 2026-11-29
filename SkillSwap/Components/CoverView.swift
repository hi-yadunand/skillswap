import SwiftUI

struct CoverView: View {
    let url: URL?
    let category: SkillCategory
    var aspectRatio: CGFloat = Theme.Size.eventCoverRatio

    var body: some View {
        Rectangle()
            .fill(Theme.Colors.surface)
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    LinearGradient(
                        colors: Theme.Colors.coverGradient,
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    .overlay {
                        Image(systemName: category.icon)
                            .font(Theme.Typography.screenTitle)
                            .foregroundStyle(Theme.Colors.brandDeep)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.image))
            .accessibilityHidden(true)
    }
}
