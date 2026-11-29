import SwiftUI

struct AppErrorAlert: ViewModifier {
    let state: AppState
    var sheetID: UUID?

    func body(content: Content) -> some View {
        content
            .alert("SkillSwap", isPresented: Binding(
                get: { state.errorSheetID == sheetID && state.presentedError != nil },
                set: { if !$0 && state.errorSheetID == sheetID { state.presentedError = nil } }
            )) {
                Button("OK") { state.presentedError = nil }
            } message: {
                Text(state.presentedError?.localizedDescription ?? "")
            }
            .onAppear {
                if let sheetID { state.errorSheetID = sheetID }
            }
            .onDisappear {
                if let sheetID, state.errorSheetID == sheetID { state.errorSheetID = nil }
            }
    }
}
