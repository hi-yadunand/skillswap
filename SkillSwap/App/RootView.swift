import SwiftUI

struct RootView: View {
    @Bindable var state: AppState

    var body: some View {
        SwiftUI.Group {
            if let profile = state.profile {
                if profile.onboardedAt == nil {
                    OnboardingView(state: state, profile: profile)
                } else {
                    CatalogView(state: state, profile: profile)
                }
            } else {
                AuthView(state: state)
            }
        }
        .modifier(AppErrorAlert(state: state))
    }
}

#Preview("Demo") {
    let state = AppState(config: nil)
    RootView(state: state)
        .tint(Theme.Colors.brandPrimary)
        .task { await state.start(arguments: ["--demo"]) }
}
