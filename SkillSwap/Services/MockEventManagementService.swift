import Foundation

struct MockEventManagementService: EventManagementService {
    let catalog: MockCatalogService
    let profiles: MockProfileService
    let onboarding: MockOnboardingService
    let rsvps: MockRsvpService

    func createGroup(_ draft: GroupDraft, ownerID: UUID) async throws -> UUID {
        guard draft.isValid, ownerID == profiles.profile.id,
              let skill = DemoSeed.skills.first(where: { $0.id == draft.skillID }) else {
            throw AppError.unavailable("Complete the group details before publishing.")
        }
        if catalog.groupRecords.contains(where: { $0.id == draft.id }) { return draft.id }
        let group = Group(
            id: draft.id, name: draft.name.trimmed, description: draft.description.trimmed,
            skillID: skill.id, category: skill.category, city: draft.city.trimmed,
            coverURL: nil, isOnline: draft.isOnline, createdBy: ownerID, memberCount: 0
        )
        catalog.groupRecords.append(group)
        onboarding.setMembership(groupID: group.id, joined: true)
        return group.id
    }

    func createEvent(_ draft: EventDraft, ownerID: UUID) async throws -> UUID {
        guard draft.isValid, ownerID == profiles.profile.id,
              let event = draft.event(id: draft.id, hostID: ownerID) else {
            throw AppError.unavailable("Complete the event details before publishing.")
        }
        if let groupID = draft.groupID,
           !catalog.groupRecords.contains(where: { $0.id == groupID && $0.createdBy == ownerID }) {
            throw AppError.unavailable("Only organizers can publish events in this group.")
        }
        if !catalog.eventRecords.contains(where: { $0.id == event.id }) { catalog.eventRecords.append(event) }
        return event.id
    }

    func completeEvent(id: UUID, checkedIn: Set<UUID>) async throws {
        try rsvps.complete(eventID: id, checkedIn: checkedIn)
    }

    func cancelEvent(id: UUID) async throws {
        try rsvps.cancelHostedEvent(eventID: id)
    }

    func creditHistory() async throws -> [CreditTransaction] {
        rsvps.transactions.filter { $0.userID == profiles.profile.id }.sorted { $0.createdAt > $1.createdAt }
    }
}
