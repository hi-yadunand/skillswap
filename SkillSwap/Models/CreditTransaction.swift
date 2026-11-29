import Foundation

struct CreditTransaction: Decodable, Identifiable {
    let id: UUID
    let userID: UUID
    let eventID: UUID?
    let sessionID: UUID?
    let amount: Int
    let reason: Reason
    let createdAt: Date

    enum Reason: String, Decodable {
        case eventHost = "event_host"
        case eventAttendee = "event_attendee"
        case eventUnpaid = "event_unpaid"
        case sessionTeacher = "session_teacher"
        case sessionLearner = "session_learner"

        var label: String {
            switch self {
            case .eventHost: "Hosted an event"
            case .eventAttendee: "Attended an event"
            case .eventUnpaid: "Event attendance, unpaid"
            case .sessionTeacher: "Taught a 1:1 session"
            case .sessionLearner: "Attended a 1:1 session"
            }
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, amount, reason
        case userID = "user_id"
        case eventID = "event_id"
        case sessionID = "session_id"
        case createdAt = "created_at"
    }
}
