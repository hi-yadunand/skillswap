import Foundation

struct Availability: Codable, Hashable {
    let weekday: Int
    let startMinute: Int
    let endMinute: Int

    enum CodingKeys: String, CodingKey {
        case weekday = "day_of_week"
        case startMinute = "start_minute"
        case endMinute = "end_minute"
    }

    var isValid: Bool {
        (0...6).contains(weekday) && (0..<1440).contains(startMinute)
            && (1...1440).contains(endMinute) && startMinute < endMinute
    }

    func slots(on day: Date, durationMinutes: Int, calendar: Calendar) -> [Date] {
        guard isValid, durationMinutes > 0, durationMinutes <= endMinute - startMinute,
              calendar.component(.weekday, from: day) - 1 == weekday else { return [] }
        return stride(from: startMinute, through: endMinute - durationMinutes, by: durationMinutes)
            .compactMap { minute in
                guard let start = calendar.date(
                    bySettingHour: minute / 60, minute: minute % 60,
                    second: 0, of: day, matchingPolicy: .strict
                ), calendar.isDate(start, inSameDayAs: day) else { return nil }
                return start
            }
    }
}
