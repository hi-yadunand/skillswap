import Foundation

struct ExploreFilters {
    enum DateRange: String, CaseIterable, Identifiable {
        case any = "Any date", today = "Today", weekend = "This weekend"
        case week = "Next 7 days", custom = "Custom dates"
        var id: Self { self }
    }

    enum Order: String, CaseIterable, Identifiable {
        case soonest = "Soonest", nearest = "Nearest", topRated = "Top rated"
        var id: Self { self }
    }

    var category: SkillCategory?
    var dateRange: DateRange = .any
    var mode: Event.Mode?
    var city = ""
    var maxCredits: Int?
    var hasSpots = false
    var order: Order = .soonest
    var fromDate = Date.now
    var throughDate = Date.now.addingTimeInterval(7 * 86_400)

    func matches(date: Date, now: Date, calendar: Calendar = .current) -> Bool {
        switch dateRange {
        case .any:
            true
        case .today:
            calendar.isDate(date, inSameDayAs: now)
        case .weekend:
            (calendar.dateIntervalOfWeekend(containing: now) ?? calendar.nextWeekend(startingAfter: now))?.contains(date) == true
        case .week:
            calendar.date(byAdding: .day, value: 7, to: now).map { date < $0 } ?? false
        case .custom:
            calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: throughDate)).map {
                date >= calendar.startOfDay(for: fromDate) && date < $0
            } ?? false
        }
    }
}
