import Foundation

struct Review: Decodable, Identifiable {
    let id: UUID
    let eventID: UUID?
    let sessionID: UUID?
    let reviewerID: UUID
    let revieweeID: UUID
    let rating: Int
    let comment: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, rating, comment
        case eventID = "event_id"
        case sessionID = "session_id"
        case reviewerID = "reviewer_id"
        case revieweeID = "reviewee_id"
        case createdAt = "created_at"
    }
}
