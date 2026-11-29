import SwiftUI

@main
struct SkillSwapApp: App {
    @State private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView(state: state)
                .tint(Theme.Colors.brandPrimary)
                .task { await state.start() }
        }
    }
}
