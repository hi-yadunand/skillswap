import Foundation

final class MockChatService: ChatService {
    private let catalog: MockCatalogService
    private let profiles: MockProfileService
    private let onboarding: MockOnboardingService
    private let rsvps: MockRsvpService
    private let safety: MockCommunitySafetyService
    private let sessions: MockSessionService
    private var records: [Message]
    private var listeners: [UUID: Listener] = [:]

    init(
        catalog: MockCatalogService, profiles: MockProfileService, onboarding: MockOnboardingService,
        rsvps: MockRsvpService, safety: MockCommunitySafetyService, sessions: MockSessionService
    ) {
        self.catalog = catalog
        self.profiles = profiles
        self.onboarding = onboarding
        self.rsvps = rsvps
        self.safety = safety
        self.sessions = sessions
        let messages = catalog.groupRecords.map { group in
            Message(
                id: UUID(), groupID: group.id, eventID: nil, sessionID: nil, senderID: group.createdBy,
                body: "Welcome! Which skill are you here to practice?", createdAt: .now.addingTimeInterval(-3_600)
            )
        }
        records = messages + catalog.eventRecords.filter { $0.hostID != profiles.profile.id }.map { event in
            Message(
                id: UUID(), groupID: nil, eventID: event.id, sessionID: nil, senderID: event.hostID,
                body: "Bring any questions you’d like to work through together.", createdAt: .now.addingTimeInterval(-1_800)
            )
        }
    }

    func summaries() async throws -> [Message] {
        let available = try await recordsVisibleToMember()
        var included: Set<UUID> = []
        return available.sorted { $0.createdAt > $1.createdAt }.filter {
            guard let id = $0.groupID ?? $0.eventID ?? $0.sessionID else { return false }
            return included.insert(id).inserted
        }
    }

    func messages(in thread: ChatThread) async throws -> [Message] {
        guard try await canChat(in: thread) else { throw AppError.unavailable("This conversation is unavailable.") }
        return records.filter { $0.belongs(to: thread) && !safety.blockedIDs.contains($0.senderID) }
    }

    func send(_ body: String, in thread: ChatThread) async throws {
        guard try await canChat(in: thread) else { throw AppError.unavailable("This conversation is unavailable.") }
        guard (1...2_000).contains(body.trimmed.count) else {
            throw AppError.unavailable("Enter a message of up to 2,000 characters.")
        }
        let message = Message(
            id: UUID(), groupID: thread.kind == .group ? thread.subjectID : nil,
            eventID: thread.kind == .event ? thread.subjectID : nil,
            sessionID: thread.kind == .session ? thread.subjectID : nil,
            senderID: profiles.profile.id, body: body.trimmed, createdAt: .now
        )
        records.append(message)
        for listener in listeners.values where listener.thread.map(message.belongs) ?? true {
            listener.continuation.yield(())
        }
    }

    func updates(for thread: ChatThread?) -> AsyncThrowingStream<Void, Error> {
        AsyncThrowingStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let id = UUID()
            listeners[id] = Listener(thread: thread, continuation: continuation)
            continuation.onTermination = { [weak self] _ in
                Task { @MainActor in self?.listeners.removeValue(forKey: id) }
            }
        }
    }

    private func recordsVisibleToMember() async throws -> [Message] {
        let memberships = try await onboarding.preferences().groups
        let groupIDs = Set(catalog.groupRecords.filter {
            memberships.contains($0.id) && !safety.blockedIDs.contains($0.createdBy)
        }.map(\.id))
        let ownRSVPs = try await rsvps.entries()
        let joined = Set(ownRSVPs.filter(\.isActive).map(\.eventID))
        let eventIDs = Set(catalog.eventRecords.filter {
            ($0.hostID == profiles.profile.id || joined.contains($0.id)) && !safety.blockedIDs.contains($0.hostID)
        }.map(\.id))
        let sessionIDs = Set(try await sessions.sessions().filter(canChatInSession).map(\.id))
        return records.filter {
            !safety.blockedIDs.contains($0.senderID)
                && ($0.groupID.map(groupIDs.contains) == true || $0.eventID.map(eventIDs.contains) == true
                    || $0.sessionID.map(sessionIDs.contains) == true)
        }
    }

    private func canChat(in thread: ChatThread) async throws -> Bool {
        switch thread.kind {
        case .group:
            guard let group = catalog.groupRecords.first(where: { $0.id == thread.subjectID }),
                  !safety.blockedIDs.contains(group.createdBy) else { return false }
            return try await onboarding.preferences().groups.contains(thread.subjectID)
        case .event:
            guard let event = catalog.eventRecords.first(where: { $0.id == thread.subjectID }),
                  !safety.blockedIDs.contains(event.hostID) else { return false }
            if event.hostID == profiles.profile.id { return true }
            return try await rsvps.entries().contains { $0.eventID == thread.subjectID && $0.isActive }
        case .session:
            return try await sessions.sessions().contains { $0.id == thread.subjectID && canChatInSession($0) }
        }
    }

    private func canChatInSession(_ session: LearningSession) -> Bool {
        guard let partner = session.otherParticipant(besides: profiles.profile.id) else { return false }
        return session.status.canChat && !safety.blockedIDs.contains(partner)
    }

    private struct Listener {
        let thread: ChatThread?
        let continuation: AsyncThrowingStream<Void, Error>.Continuation
    }
}
