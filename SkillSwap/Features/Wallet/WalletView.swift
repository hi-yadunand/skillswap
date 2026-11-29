import SwiftUI

struct WalletView: View {
    let state: AppState
    @State private var history: [CreditTransaction]?

    var body: some View {
        List {
            Section {
                Label("\(state.profile?.credits ?? 0) credits", systemImage: "circle.hexagongrid.fill")
                    .font(Theme.Typography.screenTitle)
                    .foregroundStyle(Theme.Colors.brandDeep)
                Text("Credits pay for completed events and 1:1 sessions. Host or teach to earn more.")
                    .font(Theme.Typography.body)
            }
            Section("Activity") {
                if let history {
                    if history.isEmpty {
                        Text("Credit activity appears after your first completed event or session.")
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                    ForEach(history) { transaction in
                        HStack(spacing: Theme.Spacing.m) {
                            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                                Text(transaction.reason.label)
                                Text(transaction.createdAt, format: .dateTime.day().month().year())
                                    .font(Theme.Typography.meta)
                                    .foregroundStyle(Theme.Colors.textSecondary)
                            }
                            Spacer()
                            Text(transaction.amount > 0 ? "+\(transaction.amount)" : "\(transaction.amount)")
                                .font(Theme.Typography.cardTitle)
                                .foregroundStyle(transaction.amount > 0 ? Theme.Colors.success : Theme.Colors.textPrimary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } else {
                    Button("Load credit activity") { Task { await load() } }
                }
            }
        }
        .navigationTitle("Wallet")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        if let latest = await state.loadCreditHistory() { history = latest }
    }
}
