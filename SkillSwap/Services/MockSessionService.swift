import Foundation

final class MockSessionService: SessionService {
    let catalog: MockCatalogService
    let profiles: MockProfileService
    let safety: MockCommunitySafetyService
    let ledger: MockRsvpService
    private var records: [LearningSession] = []

    init(
        catalog: MockCatalogService, profiles: MockProfileService,
        safety: MockCommunitySafetyService, ledger: MockRsvpService
    ) {
        self.catalog = catalog
        self.profiles = profiles
        self.safety = safety
        self.ledger = ledger
        if let first = catalog.personRecords.first {
            records = [
                Self.make(
                    teacher: profiles.profile.id, learner: first.id, skillID: 7,
                    scheduled: .now.addingTimeInterval(-10_800), status: .accepted
                ),
                Self.make(
                    teacher: profiles.profile.id, learner: first.id, skillID: 7,
                    scheduled: .now.addingTimeInterval(86_400), status: .requested
                )
            ]
        }
    }

    func sessions() async throws -> [LearningSession] {
        records.filter { $0.otherParticipant(besides: profiles.profile.id) != nil }
            .sorted { $0.scheduledAt > $1.scheduledAt }
    }

    func options(for teacherID: UUID) async throws -> TeacherOptions {
        guard teacherID != profiles.profile.id, !safety.blockedIDs.contains(teacherID) else {
            throw AppError.unavailable("This person’s availability is unavailable.")
        }
        let skillIDs = Set(catalog.groupRecords.filter { $0.createdBy == teacherID }.map(\.skillID))
        return TeacherOptions(
            skills: DemoSeed.skills.filter { skillIDs.contains($0.id) },
            availability: (0...6).map { Availability(weekday: $0, startMinute: 540, endMinute: 1_200) },
            timeZoneID: "Asia/Kolkata"
        )
    }

    func request(_ draft: SessionDraft, teacherID: UUID) async throws {
        if records.contains(where: { $0.id == draft.id && $0.learnerID == profiles.profile.id }) { return }
        let member = profiles.profile
        let options = try await options(for: teacherID)
        guard let skill = draft.skillID, options.skills.contains(where: { $0.id == skill }),
              let date = draft.scheduledAt, let cost = draft.cost, member.credits >= cost,
              options.slots(on: date, duration: draft.durationMinutes).contains(date) else {
            throw AppError.unavailable("Choose an available time and check your credit balance.")
        }

        let end = date.addingTimeInterval(TimeInterval(draft.durationMinutes) * 60)
        guard !records.contains(where: { existing in
            (existing.status == .requested || existing.status == .accepted)
                && (existing.otherParticipant(besides: teacherID) != nil || existing.otherParticipant(besides: member.id) != nil)
                && existing.scheduledAt < end && existing.endsAt > date
        }) else {
            throw AppError.unavailable("That time is already booked. Try another time.")
        }

        records.append(Self.make(
            id: draft.id, teacher: teacherID, learner: member.id, skillID: skill,
            scheduled: date, duration: draft.durationMinutes, mode: draft.mode, status: .requested
        ))
    }

    func update(sessionID: UUID, action: SessionAction) async throws {
        let user = profiles.profile.id
        guard let index = records.firstIndex(where: { $0.id == sessionID && $0.otherParticipant(besides: user) != nil }) else {
            throw AppError.unavailable("This session is unavailable.")
        }
        var session = records[index]
        switch action {
        case .accept, .decline:
            guard session.status == .requested, session.teacherID == user, session.scheduledAt > .now else {
                throw AppError.unavailable("This request is no longer pending.")
            }
            session.status = action == .accept ? .accepted : .declined
        case .cancel:
            if session.status == .cancelled { return }
            guard session.status == .requested || (session.status == .accepted && session.scheduledAt > .now) else {
                throw AppError.unavailable("This session can no longer be cancelled.")
            }
            session.status = .cancelled
        case .complete:
            guard session.teacherID == user else {
                throw AppError.unavailable("Only the teacher can complete this session.")
            }
            if session.status == .completed { return }
            guard session.status == .accepted, session.endsAt <= .now else {
                throw AppError.unavailable("You can complete this session after it ends.")
            }
            try ledger.settleDemoSession(session)
            session.status = .completed
        }
        records[index] = session
    }

    private static func make(
        id: UUID = UUID(), teacher: UUID, learner: UUID, skillID: Int, scheduled: Date,
        duration: Int = 60, mode: Event.Mode = .online, status: LearningSession.Status
    ) -> LearningSession {
        LearningSession(
            id: id, teacherID: teacher, learnerID: learner, skillID: skillID, mode: mode,
            scheduledAt: scheduled, durationMinutes: duration, status: status,
            meetingLink: mode == .online ? URL(string: "https://meet.jit.si/SkillSwap-\(id)") : nil
        )
    }
}
