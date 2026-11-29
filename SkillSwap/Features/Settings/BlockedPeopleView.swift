import SwiftUI

struct BlockedPeopleView: View {
    let state: AppState

    var body: some View {
        List {
            if state.blockedIDs.isEmpty {
                EmptyState(title: "No blocked people", message: "People you block appear here.", icon: "hand.raised")
            }
            ForEach(state.blockedIDs.sorted { name($0) < name($1) }, id: \.self) { id in
                HStack(spacing: Theme.Spacing.m) {
                    Text(name(id))
                    Spacer()
                    Button("Unblock") {
                        Task { _ = await state.changeBlock(for: id, blocked: false) }
                    }
                    .accessibilityLabel("Unblock \(name(id))")
                    .disabled(state.isBusy)
                }
            }
        }
        .navigationTitle("Blocked people")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func name(_ id: UUID) -> String { state.person(id)?.name ?? "Member" }
}
