import SwiftUI

struct LoadingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            shape.aspectRatio(Theme.Size.eventCoverRatio, contentMode: .fit)
            shape.frame(width: Theme.Size.skeletonTitle, height: Theme.Spacing.l)
            shape.frame(width: Theme.Size.skeletonMeta, height: Theme.Spacing.m)
        }
        .padding(Theme.Spacing.m)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading")
    }

    private var shape: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.card)
            .fill(Theme.Colors.surface)
            .phaseAnimator(reduceMotion ? [false] : [false, true]) { shape, highlighted in
                shape.opacity(highlighted ? Theme.Colors.disabledOpacity : 1)
            } animation: { _ in .easeInOut(duration: 0.85) }
    }
}
