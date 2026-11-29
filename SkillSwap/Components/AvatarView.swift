import SwiftUI

struct AvatarView: View {
    let name: String
    let url: URL?
    var localPhoto: Data?
    var size: CGFloat = Theme.Size.avatar

    var body: some View {
        SwiftUI.Group {
            if let localPhoto, let image = UIImage(data: localPhoto) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let url {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    initials
                }
            } else {
                initials
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private var initials: some View {
        Text(name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined())
            .font(Theme.Typography.cardTitle)
            .foregroundStyle(Theme.Colors.brandDeep)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Colors.surface)
    }
}
