import XCTest
@testable import SkillSwap

final class CatalogTests: XCTestCase {
    func testRecommendationsPrioritizeLearningAndExcludeFullAndPastEvents() throws {
        let now = Date.now
        let seed = DemoSeed(now: now)
        let figma = try XCTUnwrap(seed.events.first { $0.title == "Intro to Figma" })
        let guitar = try XCTUnwrap(seed.groups.first { $0.skillID == 1 })
        let ranking = CatalogRanking(
            city: "bangalore",
            preferences: OnboardingPreferences(learns: [figma.skillID], groups: [guitar.id]),
            groups: seed.groups, people: seed.people
        )

        let events = ranking.recommendedEvents(from: seed.events, now: now)
        XCTAssertEqual(events.first, figma)
        XCTAssertTrue(events.allSatisfy { $0.startsAt > now && $0.spotsLeft > 0 })
        XCTAssertEqual(ranking.recommendedGroups().first?.skillID, figma.skillID)
        XCTAssertFalse(ranking.recommendedGroups().contains(guitar))
    }

    func testEventCapacityAndLabels() throws {
        var event = try XCTUnwrap(DemoSeed().events.first)
        event.attendeeCount = event.capacity - 1
        XCTAssertEqual(event.spotsLabel, "1 spot left")
        event.attendeeCount += 1
        XCTAssertEqual(event.spotsLabel, "Full")
        XCTAssertEqual(event.creditLabel, "1 credit")
        event.creditCost = 3
        XCTAssertEqual(event.creditLabel, "3 credits")
    }
}
