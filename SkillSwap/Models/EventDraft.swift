import Foundation

struct EventDraft {
    let id = UUID()
    var groupID: UUID?
    var skillID: Int?
    var title = ""
    var description = ""
    var photo: Data?
    var startsAt = Date.now.addingTimeInterval(86_400)
    var durationMinutes = 60
    var mode = Event.Mode.inPerson
    var venue = ""
    var address = ""
    var coordinate: Coordinate?
    var capacity = 10
    var creditCost = 1

    var isValid: Bool {
        skillID != nil && (1...120).contains(title.trimmed.count) && !description.trimmed.isEmpty
            && startsAt > .now && (2...100).contains(capacity) && (1...3).contains(creditCost)
            && (15...720).contains(durationMinutes)
            && (mode == .online || (!venue.trimmed.isEmpty && !address.trimmed.isEmpty && coordinate != nil))
    }

    func event(id: UUID, hostID: UUID, coverURL: URL? = nil) -> Event? {
        guard let skillID else { return nil }
        return Event(
            id: id, groupID: groupID, hostID: hostID, skillID: skillID,
            title: title.trimmed, description: description.trimmed, coverURL: coverURL,
            mode: mode, venueName: mode == .inPerson ? venue.trimmed : nil,
            address: mode == .inPerson ? address.trimmed : nil,
            lat: mode == .inPerson ? coordinate?.latitude : nil,
            lng: mode == .inPerson ? coordinate?.longitude : nil,
            meetingLink: mode == .online ? URL(string: "https://meet.jit.si/SkillSwap-\(id)") : nil,
            startsAt: startsAt, durationMinutes: durationMinutes, capacity: capacity,
            creditCost: creditCost, attendeeCount: 0, status: .scheduled
        )
    }
}
