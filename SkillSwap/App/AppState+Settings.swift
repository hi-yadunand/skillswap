import Foundation

extension AppState {
    func deletionRequested() async -> Bool {
        guard let active else { return false }
        do {
            return try await active.settings.deletionRequested()
        } catch is CancellationError {
            return false
        } catch {
            presentedError = .operationFailed("Couldn’t load your account request status.")
            return false
        }
    }

    func requestAccountDeletion() async -> Bool {
        guard let active else { return false }
        var requested = false
        await perform("Couldn’t request account deletion. Please try again.") {
            try await active.settings.requestDeletion()
            requested = true
        }
        return requested
    }

    func changeReminders(enabled: Bool) async {
        if enabled {
            await perform("Couldn’t schedule event reminders. Check your notification settings.") {
                try await syncReminders(previous: [])
            }
        } else {
            for rsvp in rsvps { notifications.remove(for: rsvp.eventID) }
        }
    }
}
