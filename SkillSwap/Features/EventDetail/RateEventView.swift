import SwiftUI

struct RateEventView: View {
    let state: AppState
    let eventID: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var rating = 0
    @State private var comment = ""

    var body: some View {
        Form {
            RatingStars(rating: rating) { rating = $0 }
            TextField("Optional comment", text: $comment, axis: .vertical)
            Button("Submit review") {
                Task { if await state.rateEvent(id: eventID, rating: rating, comment: comment) { dismiss() } }
            }
            .disabled(rating == 0 || comment.count > 1_000 || state.isBusy)
        }
        .navigationTitle("Rate event")
        .navigationBarTitleDisplayMode(.inline)
    }
}
