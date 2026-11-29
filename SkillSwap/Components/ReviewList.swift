import SwiftUI

struct ReviewList: View {
    let state: AppState
    let personID: UUID
    @State private var reviews: [Review] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            if reviews.isEmpty {
                Text("No reviews yet.").font(Theme.Typography.meta).foregroundStyle(Theme.Colors.textSecondary)
            }
            ForEach(reviews) { review in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    RatingStars(rating: review.rating)
                    if !review.comment.isEmpty { Text(review.comment).font(Theme.Typography.body) }
                    Text(state.person(review.reviewerID)?.name ?? "SkillSwap member")
                        .font(Theme.Typography.meta)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }
        }
        .task(id: personID) { reviews = await state.reviews(of: personID) }
    }
}
