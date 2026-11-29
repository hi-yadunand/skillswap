import Foundation

extension AppState {
    var chatThreads: [ChatThread] {
        let groupThreads = discoverableGroups.filter { joinedGroupIDs.contains($0.id) }.map {
            ChatThread(kind: .group, subjectID: $0.id, title: $0.name)
        }
        let eventThreads = discoverableEvents.filter { $0.hostID == profile?.id || rsvp(for: $0.id) != nil }.map {
            ChatThread(kind: .event, subjectID: $0.id, title: $0.title)
        }
        return groupThreads + eventThreads + sessionChatThreads
    }

    func chatUpdates(thread: ChatThread? = nil) -> AsyncThrowingStream<Void, Error>? {
        active?.chat.updates(for: thread)
    }

    func chatMessages(in thread: ChatThread? = nil) async -> [Message]? {
        guard let active else { return nil }
        do {
            if let thread { return try await active.chat.messages(in: thread) }
            return try await active.chat.summaries()
        } catch is CancellationError {
            return nil
        } catch {
            presentedError = .operationFailed("Couldn’t load messages. Pull to refresh and try again.")
            return nil
        }
    }

    func sendChatMessage(_ body: String, in thread: ChatThread) async -> Bool {
        guard let active else { return false }
        var sent = false
        await perform("Couldn’t send your message. Please try again.") {
            try await active.chat.send(body, in: thread)
            sent = true
        }
        return sent
    }

    func markRead(_ thread: ChatThread, through timestamp: Date) {
        guard timestamp > lastRead(thread) else { return }
        chatReadAt[thread.id] = timestamp
        if !isDemo, let id = profile?.id {
            UserDefaults.standard.set(timestamp, forKey: readKey(thread, profileID: id))
        }
    }

    func lastRead(_ thread: ChatThread) -> Date {
        if let timestamp = chatReadAt[thread.id] { return timestamp }
        if !isDemo, let id = profile?.id,
           let timestamp = UserDefaults.standard.object(forKey: readKey(thread, profileID: id)) as? Date {
            return timestamp
        }
        return .distantPast
    }

    private func readKey(_ thread: ChatThread, profileID: UUID) -> String {
        "SkillSwap.chat.\(profileID.uuidString).\(thread.id)"
    }

    func changeBlock(for id: UUID, blocked: Bool) async -> Bool {
        guard let active, profile?.id != id else { return false }
        var saved = false
        await perform("Couldn’t update your blocked people. Please try again.") {
            try await active.safety.setBlocked(blocked, personID: id)
            if blocked {
                blockedIDs.insert(id)
            } else {
                blockedIDs.remove(id)
            }
            saved = true
            try await loadCatalog(using: active.catalog, profile: profile)
        }
        return saved
    }

    func report(_ subject: ReportSubject, reason: String) async -> Bool {
        guard let active, !reason.trimmed.isEmpty else { return false }
        var sent = false
        await perform("Couldn’t submit your report. Please try again.") {
            try await active.safety.report(subject, reason: reason.trimmed)
            sent = true
        }
        return sent
    }

    func reviews(of id: UUID) async -> [Review] {
        guard let active else { return [] }
        do {
            return try await active.reviews.reviews(of: id)
        } catch is CancellationError {
            return []
        } catch {
            presentedError = .operationFailed("Couldn’t load reviews. Please try again.")
            return []
        }
    }

    func rateEvent(id: UUID, rating: Int, comment: String) async -> Bool {
        guard let active else { return false }
        var saved = false
        await perform("Couldn’t submit the review. You can review each completed event once.") {
            try await active.reviews.rateEvent(id: id, rating: rating, comment: comment)
            saved = true
            try await loadCatalog(using: active.catalog, profile: profile)
        }
        return saved
    }
}
