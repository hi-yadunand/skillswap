import SwiftUI

struct ReportView: View {
    let state: AppState
    let subject: ReportSubject
    @Environment(\.dismiss) private var dismiss
    @State private var errorSheetID = UUID()
    @State private var reason = ""
    @State private var submitted = false

    var body: some View {
        NavigationStack {
            Form {
                if submitted {
                    Label(state.isDemo ? "Report saved in Demo mode" : "Report submitted", systemImage: "checkmark.circle")
                        .foregroundStyle(Theme.Colors.success)
                } else {
                    TextField("What happened?", text: $reason, axis: .vertical)
                    Button("Submit report") {
                        Task { submitted = await state.report(subject, reason: reason) }
                    }
                    .disabled(!(1...1_000).contains(reason.trimmed.count) || state.isBusy)
                }
            }
            .navigationTitle("Report")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(submitted ? "Done" : "Cancel") { dismiss() }
                }
            }
        }
        .modifier(AppErrorAlert(state: state, sheetID: errorSheetID))
    }
}
