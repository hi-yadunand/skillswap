import Foundation

extension AppState {
    func rsvp(for eventID: UUID) -> Rsvp? {
        rsvps.first { $0.eventID == eventID && $0.isActive }
    }

    func syncReminders(previous: [Rsvp]) async throws {
        let wasGoing = Set(previous.filter { $0.status == .going }.map(\.eventID))
        let isGoing = Set(rsvps.filter { $0.status == .going }.map(\.eventID))
        for eventID in wasGoing.subtracting(isGoing) { notifications.remove(for: eventID) }
        for event in futureEvents where isGoing.subtracting(wasGoing).contains(event.id) {
            try await notifications.schedule(for: event)
        }
    }

    func changeMembership(groupID: UUID, joined: Bool) async {
        guard let active else { return }
        await perform("Couldn’t update your group membership. Please try again.") {
            if joined {
                try await active.memberships.join(groupID: groupID)
                onboardingPreferences.groups.insert(groupID)
            } else {
                try await active.memberships.leave(groupID: groupID)
                onboardingPreferences.groups.remove(groupID)
            }
            try await loadCatalog(using: active.catalog, profile: profile)
        }
    }

    func changeRSVP(for event: Event, attending: Bool) async {
        guard let active else { return }
        await perform("Couldn’t update your RSVP. Please try again.") {
            if attending {
                try await active.rsvps.attend(eventID: event.id)
            } else {
                try await active.rsvps.cancel(eventID: event.id)
            }
            rsvps = try await active.rsvps.entries()
            if rsvp(for: event.id)?.status == .going {
                do {
                    try await notifications.schedule(for: event)
                } catch {
                    presentedError = .operationFailed("Your RSVP is saved. Event reminders couldn’t be scheduled.")
                }
            } else {
                notifications.remove(for: event.id)
            }
            try await loadCatalog(using: active.catalog, profile: profile)
        }
    }

    func loadAttendees(eventID: UUID) async -> [Participant]? {
        guard let active else { return nil }
        do {
            return try await active.rsvps.attendees(eventID: eventID)
        } catch is CancellationError {
            return nil
        } catch {
            presentedError = .operationFailed("Couldn’t load the attendee list. Please try again.")
            return nil
        }
    }

    func loadGroupMembers(groupID: UUID) async -> [Participant] {
        guard let active else { return [] }
        do {
            return try await active.memberships.members(groupID: groupID)
        } catch is CancellationError {
            return []
        } catch {
            presentedError = .operationFailed("Couldn’t load the group members. Please try again.")
            return []
        }
    }
}
