import Foundation

struct Event: Codable, Identifiable, Hashable {
    enum Mode: String, Codable, CaseIterable, Identifiable {
        case online
        case inPerson = "in_person"

        var id: Self { self }
        var label: String { self == .online ? "Online" : "In person" }
    }

    enum Status: String, Codable {
        case scheduled, completed, cancelled
    }

    let id: UUID
    var groupID: UUID?
    var hostID: UUID
    var skillID: Int
    var title: String
    var description: String
    var coverURL: URL?
    var mode: Mode
    var venueName: String?
    var address: String?
    var lat: Double?
    var lng: Double?
    var meetingLink: URL?
    var startsAt: Date
    var durationMinutes: Int
    var capacity: Int
    var creditCost: Int
    var attendeeCount: Int
    var status: Status

    var locationLabel: String { mode == .online ? mode.label : venueName ?? address ?? mode.label }
    var spotsLeft: Int { max(0, capacity - attendeeCount) }

    var creditLabel: String { creditCost == 1 ? "1 credit" : "\(creditCost) credits" }
    var spotsLabel: String {
        switch spotsLeft {
        case 0: "Full"
        case 1: "1 spot left"
        default: "\(spotsLeft) spots left"
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, title, description, mode, address, lat, lng, capacity, status
        case groupID = "group_id"
        case hostID = "host_id"
        case skillID = "skill_id"
        case coverURL = "cover_url"
        case venueName = "venue_name"
        case meetingLink = "meeting_link"
        case startsAt = "starts_at"
        case durationMinutes = "duration_min"
        case creditCost = "credit_cost"
        case attendeeCount = "attendee_count"
    }
}
