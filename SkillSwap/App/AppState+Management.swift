import Foundation

extension AppState {
    func publishGroup(_ draft: GroupDraft) async -> Bool {
        guard draft.isValid, let active, let userID = profile?.id else { return false }
        var published = false
        await perform("Couldn’t publish your group. Please try again.") {
            let id = try await active.management.createGroup(draft, ownerID: userID)
            if isDemo { demoCovers[id] = draft.photo }
            onboardingPreferences.groups.insert(id)
            published = true
            try await loadCatalog(using: active.catalog, profile: profile)
        }
        return published
    }

    func publishEvent(_ draft: EventDraft) async -> Bool {
        guard draft.isValid, let active, let userID = profile?.id else { return false }
        var published = false
        await perform("Couldn’t publish your event. Please try again.") {
            let id = try await active.management.createEvent(draft, ownerID: userID)
            if isDemo { demoCovers[id] = draft.photo }
            published = true
            try await loadCatalog(using: active.catalog, profile: profile)
        }
        return published
    }

    func completeEvent(id: UUID, checkedIn: Set<UUID>) async -> Bool {
        guard let active, let userID = profile?.id else { return false }
        var completed = false
        await perform("Couldn’t complete the event. Please try again.") {
            try await active.management.completeEvent(id: id, checkedIn: checkedIn)
            completed = true
            profile = try await active.profile.currentProfile(userID: userID)
            try await loadCatalog(using: active.catalog, profile: profile)
        }
        return completed
    }

    func cancelEvent(id: UUID) async {
        guard let active else { return }
        await perform("Couldn’t cancel the event. Please try again.") {
            try await active.management.cancelEvent(id: id)
            try await loadCatalog(using: active.catalog, profile: profile)
        }
    }

    func loadCreditHistory() async -> [CreditTransaction]? {
        guard let active else { return nil }
        do {
            let history = try await active.management.creditHistory()
            if let userID = profile?.id {
                profile = try await active.profile.currentProfile(userID: userID)
            }
            return history
        } catch is CancellationError {
            return nil
        } catch {
            presentedError = .operationFailed("Couldn’t load credit activity. Please try again.")
            return nil
        }
    }
}
