import Foundation

struct TeacherOptions: Decodable {
    let skills: [Skill]
    let availability: [Availability]
    let timeZoneID: String

    enum CodingKeys: String, CodingKey {
        case skills, availability
        case timeZoneID = "time_zone"
    }

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneID) ?? .current
        return calendar
    }

    func slots(on day: Date, duration: Int, now: Date = .now) -> [Date] {
        Array(Set(availability.flatMap { $0.slots(on: day, durationMinutes: duration, calendar: calendar) }))
            .filter { $0 > now }
            .sorted()
    }
}
