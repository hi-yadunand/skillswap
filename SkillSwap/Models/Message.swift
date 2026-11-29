import Foundation

struct Message: Decodable, Identifiable, Equatable {
    let id: UUID
    let groupID: UUID?
    let eventID: UUID?
    let sessionID: UUID?
    let senderID: UUID
    let body: String
    let createdAt: Date

    func belongs(to thread: ChatThread) -> Bool {
        switch thread.kind {
        case .group: groupID == thread.subjectID
        case .event: eventID == thread.subjectID
        case .session: sessionID == thread.subjectID
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, body
        case groupID = "group_id"
        case eventID = "event_id"
        case sessionID = "session_id"
        case senderID = "sender_id"
        case createdAt = "created_at"
    }
}
