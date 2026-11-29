import Foundation

struct LearningSession: Decodable, Identifiable {
    enum Status: String, Codable {
        case requested, accepted, declined, completed, cancelled
        var label: String { rawValue.capitalized }
        var canChat: Bool { self == .accepted || self == .completed || self == .requested }
    }

    let id: UUID
    let teacherID: UUID
    let learnerID: UUID
    let skillID: Int
    let mode: Event.Mode
    let scheduledAt: Date
    let durationMinutes: Int
    var status: Status
    let meetingLink: URL?

    var endsAt: Date { scheduledAt.addingTimeInterval(TimeInterval(durationMinutes) * 60) }
    var cost: Int { CreditRules.sessionCost(durationMinutes: durationMinutes) ?? 0 }

    func otherParticipant(besides userID: UUID) -> UUID? {
        if userID == teacherID { return learnerID }
        if userID == learnerID { return teacherID }
        return nil
    }

    enum CodingKeys: String, CodingKey {
        case id, mode, status
        case teacherID = "teacher_id"
        case learnerID = "learner_id"
        case skillID = "skill_id"
        case scheduledAt = "scheduled_at"
        case durationMinutes = "duration_min"
        case meetingLink = "meeting_link"
    }
}
