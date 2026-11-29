import SwiftUI

struct RateReviewView: View {
    enum Target {
        case event(UUID)
        case session(UUID)
    }

    let state: AppState
    let target: Target
    @Environment(\.dismiss) private var dismiss
    @State private var rating = 0
    @State private var comment = ""

    var body: some View {
        Form {
            RatingStars(rating: rating) { rating = $0 }
            TextField("Optional comment", text: $comment, axis: .vertical)
            Button("Submit review") { Task { await submit() } }
                .disabled(rating == 0 || comment.count > 1_000 || state.isBusy)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var title: String {
        switch target {
        case .event: "Rate event"
        case .session: "Rate session"
        }
    }

    private func submit() async {
        let saved: Bool
        switch target {
        case .event(let id): saved = await state.rateEvent(id: id, rating: rating, comment: comment)
        case .session(let id): saved = await state.rateSession(id: id, rating: rating, comment: comment)
        }
        if saved { dismiss() }
    }
}
