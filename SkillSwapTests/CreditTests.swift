import XCTest
@testable import SkillSwap

final class CreditTests: XCTestCase {
    func testEventEarningsRespectCapacityAndCost() {
        XCTAssertEqual(CreditRules.eventEarnings(paidAttendees: 12, capacity: 10, cost: 2), 20)
        XCTAssertEqual(CreditRules.eventEarnings(paidAttendees: 4, capacity: 10, cost: 1), 4)
        XCTAssertEqual(CreditRules.eventEarnings(paidAttendees: 0, capacity: 10, cost: 1), 0)
    }

    @MainActor
    func testHostSettlementUsesCheckInsAndIsIdempotent() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        let host = try XCTUnwrap(app.profile)
        let event = try XCTUnwrap(app.events.first { $0.hostID == host.id && $0.startsAt < .now })
        let loaded = await app.loadAttendees(eventID: event.id)
        let attendees = try XCTUnwrap(loaded)
        let attendee = try XCTUnwrap(attendees.first)

        let first = await app.completeEvent(id: event.id, checkedIn: [attendee.id])
        let retry = await app.completeEvent(id: event.id, checkedIn: [attendee.id])
        XCTAssertTrue(first)
        XCTAssertTrue(retry)
        XCTAssertEqual(app.profile?.credits, host.credits + event.creditCost)
        XCTAssertEqual(app.events.first(where: { $0.id == event.id })?.attendeeCount, 1)
        let history = await app.loadCreditHistory()
        XCTAssertEqual(history?.count, 1)
        XCTAssertEqual(history?.first?.amount, event.creditCost)
    }

    @MainActor
    func testDemoCreatesAnOrganizerGroupAndEventWithoutDuplicateRetries() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        var group = GroupDraft()
        group.name = "Swift Study Circle"
        group.description = "Practice building small apps."
        group.city = "Bangalore"
        group.skillID = 15
        let created = await app.publishGroup(group)
        let repeated = await app.publishGroup(group)
        XCTAssertTrue(created)
        XCTAssertTrue(repeated)
        XCTAssertEqual(app.groups.filter { $0.id == group.id }.count, 1)
        XCTAssertEqual(app.groups.first(where: { $0.id == group.id })?.memberCount, 1)

        var event = EventDraft()
        event.title = "Swift Study Night"
        event.description = "Write our first SwiftUI view."
        event.mode = .online
        event.groupID = group.id
        event.skillID = group.skillID
        let published = await app.publishEvent(event)
        XCTAssertTrue(published)
        let record = try XCTUnwrap(app.events.first { $0.id == event.id })
        XCTAssertEqual(record.meetingLink?.host, "meet.jit.si")
        XCTAssertEqual(record.groupID, group.id)
    }
}
