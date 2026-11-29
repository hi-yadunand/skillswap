import XCTest
@testable import SkillSwap

final class RsvpTests: XCTestCase {
    @MainActor
    func testCancellingAnRSVPPromotesOldestWaitlistEntry() async throws {
        let seed = DemoSeed()
        let catalog = MockCatalogService(seed: seed)
        let owner = seed.profile
        let profiles = MockProfileService(profile: owner)
        let service = MockRsvpService(catalog: catalog, profiles: profiles)
        let index = try XCTUnwrap(catalog.eventRecords.indices.first)
        catalog.eventRecords[index].capacity = catalog.eventRecords[index].attendeeCount + 1
        let event = catalog.eventRecords[index]

        try await service.attend(eventID: event.id)
        let first = joiner(named: "First")
        profiles.profile = first
        try await service.attend(eventID: event.id)
        let initiallyWaitlisted = try await service.entries().first
        XCTAssertEqual(initiallyWaitlisted?.position, 1)

        let second = joiner(named: "Second")
        profiles.profile = second
        try await service.attend(eventID: event.id)
        let next = try await service.entries().first
        XCTAssertEqual(next?.position, 2)

        profiles.profile = owner
        try await service.cancel(eventID: event.id)
        profiles.profile = first
        let promoted = try await service.entries().first
        XCTAssertEqual(promoted?.status, .going)
        XCTAssertEqual(catalog.eventRecords[index].attendeeCount, event.capacity)
        XCTAssertEqual(profiles.profile.credits, 3)

        profiles.profile = second
        let firstInLine = try await service.entries().first
        XCTAssertEqual(firstInLine?.position, 1)
    }

    @MainActor
    func testDemoSchedulesAndRemovesReminderWithRSVP() async throws {
        let notifications = MockNotificationService()
        let app = AppState(config: nil, notifications: notifications)
        await app.start(arguments: ["--demo"])
        let event = try XCTUnwrap(app.events.first)
        await app.changeRSVP(for: event, attending: true)
        XCTAssertEqual(app.rsvp(for: event.id)?.status, .going)
        XCTAssertTrue(notifications.scheduled.contains(event.id))
        await app.changeRSVP(for: event, attending: false)
        XCTAssertNil(app.rsvp(for: event.id))
        XCTAssertFalse(notifications.scheduled.contains(event.id))
    }

    private func joiner(named name: String) -> Profile {
        Profile(
            id: UUID(), name: name, city: "Bangalore", bio: "",
            photoURL: nil, isVerified: false, credits: 3, averageRating: 0, reviewCount: 0
        )
    }
}
