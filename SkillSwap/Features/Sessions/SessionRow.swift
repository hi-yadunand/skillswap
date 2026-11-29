import SwiftUI

struct SessionRow: View {
    let state: AppState
    let session: LearningSession

    var body: some View {
        NavigationLink {
            SessionDetailView(state: state, initialSession: session)
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                EventDateLabel(date: session.scheduledAt)
                Text(state.sessionTitle(session))
                    .font(Theme.Typography.cardTitle)
                    .foregroundStyle(Theme.Colors.brandDeep)
                Text("\(partnerName) · \(session.status.label)")
                    .font(Theme.Typography.meta)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.m)
            .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }

    private var partnerName: String {
        if let user = state.profile?.id, let partner = session.otherParticipant(besides: user) {
            return state.person(partner)?.name ?? "SkillSwap member"
        }
        return "SkillSwap member"
    }
}
