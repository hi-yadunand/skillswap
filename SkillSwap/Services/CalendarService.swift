import EventKit

@MainActor
protocol CalendarService {
    func calendarEvent(from event: Event, in store: EKEventStore) -> EKEvent
}

struct SystemCalendarService: CalendarService {
    func calendarEvent(from event: Event, in store: EKEventStore) -> EKEvent {
        let entry = EKEvent(eventStore: store)
        entry.title = event.title
        entry.startDate = event.startsAt
        entry.endDate = event.startsAt.addingTimeInterval(TimeInterval(event.durationMinutes) * 60)
        entry.location = event.mode == .online ? event.mode.label : event.address ?? event.venueName
        entry.notes = event.description
        return entry
    }
}

struct MockCalendarService: CalendarService {
    func calendarEvent(from event: Event, in store: EKEventStore) -> EKEvent {
        SystemCalendarService().calendarEvent(from: event, in: store)
    }
}
