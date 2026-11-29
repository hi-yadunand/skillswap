import XCTest
@testable import SkillSwap

final class CommunityTests: XCTestCase {
    @MainActor
    func testGroupChatRequiresMembershipAndRespectsBlocks() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        let group = try XCTUnwrap(app.groups.first)
        let thread = ChatThread(kind: .group, subjectID: group.id, title: group.name)

        let rejected = await app.sendChatMessage("Hello", in: thread)
        XCTAssertFalse(rejected)
        app.presentedError = nil
        await app.changeMembership(groupID: group.id, joined: true)
        XCTAssertTrue(app.chatThreads.contains(thread))
        let sent = await app.sendChatMessage("  Hello, everyone!  ", in: thread)
        XCTAssertTrue(sent)
        let messages = await app.chatMessages(in: thread)
        XCTAssertEqual(messages?.last?.body, "Hello, everyone!")

        let blocked = await app.changeBlock(for: group.createdBy, blocked: true)
        XCTAssertTrue(blocked)
        XCTAssertFalse(app.chatThreads.contains(thread))
        XCTAssertFalse(app.discoverableGroups.contains { $0.id == group.id })
        XCTAssertTrue(app.joinedGroupIDs.contains(group.id))
        let rejectedAfterBlock = await app.sendChatMessage("Can you see this?", in: thread)
        XCTAssertFalse(rejectedAfterBlock)
    }

    @MainActor
    func testOnlyOneReviewCanBeSubmittedForCompletedAttendance() async throws {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        let event = try XCTUnwrap(app.events.first { $0.status == .completed })
        let first = await app.rateEvent(id: event.id, rating: 5, comment: "Great practice session")
        let second = await app.rateEvent(id: event.id, rating: 4, comment: "Duplicate")
        XCTAssertTrue(first)
        XCTAssertFalse(second)
        let reviews = await app.reviews(of: event.hostID)
        XCTAssertEqual(reviews.filter { $0.reviewerID == app.profile?.id }.count, 1)
    }
}
