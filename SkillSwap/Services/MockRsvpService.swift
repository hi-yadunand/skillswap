import Foundation

final class MockRsvpService: RsvpService {
    private let catalog: MockCatalogService
    private let profiles: MockProfileService
    private let demoAttendees: [Participant]
    private var roster: [UUID: [Rsvp]]
    private var otherBalances: [UUID: Int] = [:]
    private(set) var transactions: [CreditTransaction] = []

    init(catalog: MockCatalogService, profiles: MockProfileService) {
        self.catalog = catalog
        self.profiles = profiles
        demoAttendees = ["Riya", "Aditya", "Sana", "Vikram", "Anika", "Kabir", "Tara", "Ishan", "Saira", "Arjun", "Neha", "Dev"].map {
            Participant(id: UUID(), name: $0, photoURL: nil, role: nil)
        }
        let participants = demoAttendees
        let demoUser = profiles.profile.id
        roster = Dictionary(uniqueKeysWithValues: catalog.eventRecords.map { event in
            let rows = participants.prefix(event.attendeeCount).enumerated().map { offset, participant in
                let id = event.status == .completed && offset == 0 ? demoUser : participant.id
                return Rsvp(
                    eventID: event.id, userID: id, status: event.status == .completed ? .attended : .going,
                    createdAt: event.startsAt.addingTimeInterval(-86_400)
                )
            }
            return (event.id, rows)
        })
    }

    func entries() async throws -> [Rsvp] {
        let userID = profiles.profile.id
        return roster.values.compactMap { rows in
            guard var own = rows.first(where: { $0.userID == userID }) else { return nil }
            if own.status == .waitlist {
                own.position = rows.filter {
                    $0.status == .waitlist
                        && ($0.createdAt, $0.userID.uuidString) < (own.createdAt, own.userID.uuidString)
                }.count + 1
            }
            return own
        }
    }

    func attend(eventID: UUID) async throws {
        let eventIndex = try bookableEvent(eventID)
        let event = catalog.eventRecords[eventIndex]
        let user = profiles.profile
        guard user.id != event.hostID else {
            throw AppError.unavailable("Hosts already have a place at their own events.")
        }
        var rows = roster[eventID, default: []]
        guard !rows.contains(where: { $0.userID == user.id && $0.isActive }) else {
            throw AppError.unavailable("You already have an RSVP for this event.")
        }
        guard user.credits >= event.creditCost else {
            throw AppError.unavailable("You need more credits to attend.")
        }
        let going = event.spotsLeft > 0
        rows.removeAll { $0.userID == user.id }
        rows.append(Rsvp(eventID: eventID, userID: user.id, status: going ? .going : .waitlist, createdAt: .now))
        roster[eventID] = rows
        if going { catalog.eventRecords[eventIndex].attendeeCount += 1 }
    }

    func cancel(eventID: UUID) async throws {
        let eventIndex = try bookableEvent(eventID)
        let userID = profiles.profile.id
        var rows = roster[eventID, default: []]
        guard let rowIndex = rows.firstIndex(where: { $0.userID == userID && $0.isActive }) else { return }
        let wasGoing = rows[rowIndex].status == .going
        rows[rowIndex].status = .cancelled
        if wasGoing {
            if let next = Rsvp.firstWaitlisted(in: rows), let index = rows.firstIndex(where: { $0.userID == next }) {
                rows[index].status = .going
            } else {
                catalog.eventRecords[eventIndex].attendeeCount -= 1
            }
        }
        roster[eventID] = rows
    }

    func attendees(eventID: UUID) async throws -> [Participant] {
        guard let event = catalog.eventRecords.first(where: { $0.id == eventID }) else { return [] }
        let user = profiles.profile
        let rows = roster[eventID, default: []]
        guard event.hostID == user.id || rows.contains(where: { $0.userID == user.id && $0.isActive }) else {
            return []
        }
        let people = demoAttendees + [Participant(id: user.id, name: user.name, photoURL: user.photoURL, role: nil)]
        return rows.compactMap { row in
            guard row.status == .going || row.status == .attended else { return nil }
            return people.first(where: { $0.id == row.userID })
        }
    }

    func complete(eventID: UUID, checkedIn: Set<UUID>) throws {
        guard let index = catalog.eventRecords.firstIndex(where: { $0.id == eventID }),
              catalog.eventRecords[index].hostID == profiles.profile.id else {
            throw AppError.unavailable("Only the host can complete this event.")
        }
        let event = catalog.eventRecords[index]
        if event.status == .completed { return }
        guard event.status == .scheduled, event.startsAt <= .now else {
            throw AppError.unavailable("You can complete the event after it starts.")
        }

        var rows = roster[eventID, default: []]
        let going = Set(rows.filter { $0.status == .going }.map(\.userID))
        guard checkedIn.isSubset(of: going) else {
            throw AppError.unavailable("An attendee is no longer on the check-in list.")
        }

        var paid = 0
        for rowIndex in rows.indices {
            let userID = rows[rowIndex].userID
            if rows[rowIndex].status == .going && checkedIn.contains(userID) {
                rows[rowIndex].status = .attended
                let balance = otherBalances[userID, default: 3]
                let canPay = balance >= event.creditCost
                if canPay {
                    otherBalances[userID] = balance - event.creditCost
                    paid += 1
                }
                record(
                    userID: userID, eventID: eventID, amount: canPay ? -event.creditCost : 0,
                    reason: canPay ? .eventAttendee : .eventUnpaid
                )
            } else if rows[rowIndex].isActive {
                rows[rowIndex].status = .cancelled
            }
        }
        let earnings = CreditRules.eventEarnings(paidAttendees: paid, capacity: event.capacity, cost: event.creditCost)
        profiles.profile.credits += earnings
        record(userID: event.hostID, eventID: eventID, amount: earnings, reason: .eventHost)
        roster[eventID] = rows
        catalog.eventRecords[index].status = .completed
        catalog.eventRecords[index].attendeeCount = checkedIn.count
    }

    func cancelHostedEvent(eventID: UUID) throws {
        guard let index = catalog.eventRecords.firstIndex(where: {
            $0.id == eventID && $0.hostID == profiles.profile.id
        }) else {
            throw AppError.unavailable("Only the host can cancel this event.")
        }
        if catalog.eventRecords[index].status == .cancelled { return }
        _ = try bookableEvent(eventID)
        catalog.eventRecords[index].status = .cancelled
        catalog.eventRecords[index].attendeeCount = 0
        roster[eventID] = roster[eventID, default: []].map { row in
            var row = row
            if row.isActive { row.status = .cancelled }
            return row
        }
    }

    func settleDemoSession(_ session: LearningSession) throws {
        let cost = session.cost
        let learnerBalance = otherBalances[session.learnerID, default: 3]
        guard cost > 0, learnerBalance >= cost else {
            throw AppError.unavailable("The learner needs more credits before settlement.")
        }
        otherBalances[session.learnerID] = learnerBalance - cost
        profiles.profile.credits += cost
        transactions.append(CreditTransaction(
            id: UUID(), userID: session.teacherID, eventID: nil, sessionID: session.id,
            amount: cost, reason: .sessionTeacher, createdAt: .now
        ))
        transactions.append(CreditTransaction(
            id: UUID(), userID: session.learnerID, eventID: nil, sessionID: session.id,
            amount: -cost, reason: .sessionLearner, createdAt: .now
        ))
    }

    private func record(userID: UUID, eventID: UUID, amount: Int, reason: CreditTransaction.Reason) {
        transactions.append(CreditTransaction(
            id: UUID(), userID: userID, eventID: eventID, sessionID: nil,
            amount: amount, reason: reason, createdAt: .now
        ))
    }

    private func bookableEvent(_ eventID: UUID) throws -> Int {
        guard let index = catalog.eventRecords.firstIndex(where: {
            $0.id == eventID && $0.status == .scheduled && $0.startsAt > .now
        }) else {
            throw AppError.unavailable("RSVPs are closed for this event.")
        }
        return index
    }
}
