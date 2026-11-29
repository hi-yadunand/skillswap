import XCTest
@testable import SkillSwap

final class SessionTests: XCTestCase {
    func testWholeHoursCostOneCreditPerHour() {
        XCTAssertEqual(CreditRules.sessionCost(durationMinutes: 60), 1)
        XCTAssertEqual(CreditRules.sessionCost(durationMinutes: 120), 2)
        XCTAssertEqual(CreditRules.sessionCost(durationMinutes: 180), 3)
        XCTAssertNil(CreditRules.sessionCost(durationMinutes: 90))
    }

    @MainActor
    func testDemoRequestFromAvailabilitySupportsPrivateChat() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        let teacher = try XCTUnwrap(app.people.first)
        let fetchedOptions = await app.teachingOptions(for: teacher.id)
        let options = try XCTUnwrap(fetchedOptions)
        let day = try XCTUnwrap(options.calendar.date(byAdding: .day, value: 3, to: .now))
        let skill = try XCTUnwrap(options.skills.first)
        let slot = try XCTUnwrap(options.slots(on: day, duration: 60).first)

        var draft = SessionDraft()
        draft.skillID = skill.id
        draft.scheduledAt = slot
        let requested = await app.requestSession(draft, teacherID: teacher.id)
        let retry = await app.requestSession(draft, teacherID: teacher.id)
        XCTAssertTrue(requested)
        XCTAssertTrue(retry)
        XCTAssertEqual(app.sessions.filter { $0.id == draft.id }.count, 1)
        XCTAssertEqual(app.profile?.credits, 3)

        let thread = try XCTUnwrap(app.sessionChatThreads.first { $0.subjectID == draft.id })
        let sent = await app.sendChatMessage("Could we start with the basics?", in: thread)
        XCTAssertTrue(sent)
        let messages = await app.chatMessages(in: thread)
        XCTAssertEqual(messages?.first?.sessionID, draft.id)
    }

    @MainActor
    func testTeacherCanRespondCompleteAndReviewOnlyOnce() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        let request = try XCTUnwrap(app.pendingTeachingRequests.first)
        await app.updateSession(request.id, action: .accept)
        XCTAssertEqual(app.sessions.first(where: { $0.id == request.id })?.status, .accepted)

        let past = try XCTUnwrap(app.sessions.first { $0.endsAt <= .now })
        await app.updateSession(past.id, action: .complete)
        await app.updateSession(past.id, action: .complete)
        XCTAssertEqual(app.sessions.first(where: { $0.id == past.id })?.status, .completed)
        XCTAssertEqual(app.profile?.credits, 4)
        let history = await app.loadCreditHistory()
        XCTAssertEqual(history?.filter { $0.sessionID == past.id }.count, 1)

        let first = await app.rateSession(id: past.id, rating: 5, comment: "Good practice")
        let repeated = await app.rateSession(id: past.id, rating: 5, comment: "Repeat")
        XCTAssertTrue(first)
        XCTAssertFalse(repeated)
    }
}
