import Foundation

extension AppState {
    var pendingTeachingRequests: [LearningSession] {
        sessions.filter { $0.teacherID == profile?.id && $0.status == .requested && $0.scheduledAt > .now }
            .sorted { $0.scheduledAt < $1.scheduledAt }
    }

    var sessionChatThreads: [ChatThread] {
        guard let viewer = profile?.id else { return [] }
        return sessions.compactMap { session in
            guard session.status.canChat, let partnerID = session.otherParticipant(besides: viewer),
                  !blockedIDs.contains(partnerID) else { return nil }
            return ChatThread(kind: .session, subjectID: session.id, title: sessionTitle(session))
        }
    }

    func sessionTitle(_ session: LearningSession) -> String {
        let name = skillName(for: session.skillID)
        return name.isEmpty ? "1:1 session" : "\(name) 1:1"
    }

    func teachingOptions(for teacherID: UUID) async -> TeacherOptions? {
        guard let active else { return nil }
        do {
            return try await active.sessions.options(for: teacherID)
        } catch is CancellationError {
            return nil
        } catch {
            presentedError = error as? AppError ?? .operationFailed("Couldn’t load availability. Please try again.")
            return nil
        }
    }

    func requestSession(_ draft: SessionDraft, teacherID: UUID) async -> Bool {
        guard let active, let profile, teacherID != profile.id,
              let cost = draft.cost, profile.credits >= cost else { return false }
        var submitted = false
        await perform("Couldn’t request that time. Check availability and try again.") {
            try await active.sessions.request(draft, teacherID: teacherID)
            submitted = true
            sessions = try await active.sessions.sessions()
        }
        return submitted
    }

    func updateSession(_ sessionID: UUID, action: SessionAction) async {
        guard let active, let viewer = profile?.id else { return }
        await perform("Couldn’t update your session. Please try again.") {
            try await active.sessions.update(sessionID: sessionID, action: action)
            sessions = try await active.sessions.sessions()
            profile = try await active.profile.currentProfile(userID: viewer)
        }
    }

    func rateSession(id: UUID, rating: Int, comment: String) async -> Bool {
        guard let active else { return false }
        var submitted = false
        await perform("Couldn’t submit the review. You can review each completed session once.") {
            try await active.reviews.rateSession(id: id, rating: rating, comment: comment)
            submitted = true
            try await loadCatalog(using: active.catalog, profile: profile)
        }
        return submitted
    }
}
