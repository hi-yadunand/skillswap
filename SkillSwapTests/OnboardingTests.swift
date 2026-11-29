import XCTest
@testable import SkillSwap

final class OnboardingTests: XCTestCase {
    @MainActor
    func testDemoOnboardingRequiresLearningSkillAndUpdatesMembership() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        await app.loadSkills()
        let skill = try XCTUnwrap(app.skills.first)
        let group = try XCTUnwrap(app.groups.first)
        XCTAssertEqual(app.skills.count, 60)
        XCTAssertEqual(app.groups.count, 8)
        XCTAssertEqual(app.events.count, 12)

        var draft = OnboardingDraft()
        draft.name = "  Mira  "
        draft.city = "Bangalore"
        let missingSkill = await app.finishOnboarding(draft)
        XCTAssertFalse(missingSkill)
        XCTAssertNil(app.profile?.onboardedAt)

        draft.learns.insert(skill.id)
        draft.teaches[skill.id] = .intermediate
        draft.interests.insert(skill.category)
        draft.availability = [Availability(weekday: 5, startMinute: 540, endMinute: 660)]
        draft.groups.insert(group.id)
        let saved = await app.finishOnboarding(draft)
        XCTAssertTrue(saved)
        XCTAssertEqual(app.profile?.name, "Mira")
        XCTAssertNotNil(app.profile?.onboardedAt)
        XCTAssertEqual(app.learnedSkillIDs, [skill.id])
        XCTAssertEqual(app.onboardingPreferences.teaches, draft.teaches)
        XCTAssertEqual(app.onboardingPreferences.interests, draft.interests)
        XCTAssertEqual(app.onboardingPreferences.availability, draft.availability)
        XCTAssertTrue(app.joinedGroupIDs.contains(group.id))

        await app.refreshCatalog()
        XCTAssertEqual(app.groups.first { $0.id == group.id }?.memberCount, group.memberCount + 1)
    }

    func testWeeklyAvailabilityYieldsOnlyFittingSlots() throws {
        let zone = try XCTUnwrap(TimeZone(identifier: "Asia/Kolkata"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let friday = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 4)))
        let window = Availability(weekday: 5, startMinute: 540, endMinute: 690)
        let slots = window.slots(on: friday, durationMinutes: 60, calendar: calendar)
        XCTAssertEqual(slots.map { calendar.component(.hour, from: $0) }, [9, 10])
        XCTAssertTrue(window.slots(on: friday, durationMinutes: 151, calendar: calendar).isEmpty)
    }
}
