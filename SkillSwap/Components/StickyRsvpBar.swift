import SwiftUI

struct StickyRsvpBar: View {
    let event: Event
    let status: Rsvp?
    let isHost: Bool
    let state: AppState

    private var balance: Int { state.profile?.credits ?? 0 }
    let action: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Theme.Spacing.m) {
                details
                actionButton
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                details
                actionButton
            }
        }
        .padding(Theme.Spacing.l)
        .background(Theme.Colors.background)
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.Colors.separator).frame(height: Theme.Size.border)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(event.creditLabel).font(Theme.Typography.cardTitle)
            Text(status?.position.map { "Waitlist position \($0)" } ?? event.spotsLabel)
                .font(Theme.Typography.meta)
                .foregroundStyle(Theme.Colors.textSecondary)
            if !isHost && status == nil && balance < event.creditCost && event.status == .scheduled {
                NavigationLink("How to earn credits") { WalletView(state: state) }
                    .font(Theme.Typography.meta)
                    .frame(minHeight: Theme.Size.control)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var actionButton: some View {
        PrimaryButton(title: title, kind: status == nil ? .primary : .secondary, action: action)
            .disabled(!isAvailable || state.isBusy)
            .opacity(isAvailable && !state.isBusy ? 1 : Theme.Colors.disabledOpacity)
    }

    private var isAvailable: Bool {
        event.status == .scheduled && event.startsAt > .now && !isHost
            && (status != nil || balance >= event.creditCost)
    }

    private var title: String {
        if event.status == .cancelled { return "Event cancelled" }
        if event.status != .scheduled || event.startsAt <= .now { return "Event ended" }
        if isHost { return "You’re hosting" }
        if status?.status == .going { return "You’re going (Cancel)" }
        if status?.status == .waitlist { return "Leave waitlist" }
        if balance < event.creditCost { return "Not enough credits" }
        return event.spotsLeft == 0 ? "Join waitlist" : "Attend"
    }
}
