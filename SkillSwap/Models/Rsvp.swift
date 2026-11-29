import Foundation

struct Rsvp: Codable, Identifiable, Equatable {
    enum Status: String, Codable { case going, waitlist, cancelled, attended }

    let eventID: UUID
    let userID: UUID
    var status: Status
    var createdAt: Date
    var position: Int?

    var id: UUID { eventID }
    var isActive: Bool { status != .cancelled }

    enum CodingKeys: String, CodingKey {
        case status, position
        case eventID = "event_id"
        case userID = "user_id"
        case createdAt = "created_at"
    }

    static func firstWaitlisted(in entries: [Rsvp]) -> UUID? {
        entries.filter { $0.status == .waitlist }.min {
            ($0.createdAt, $0.userID.uuidString) < ($1.createdAt, $1.userID.uuidString)
        }?.userID
    }
}
