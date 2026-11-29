import Foundation
import Supabase

@MainActor
protocol GroupMembershipService {
    func join(groupID: UUID) async throws
    func leave(groupID: UUID) async throws
    func members(groupID: UUID) async throws -> [Participant]
}

struct LiveGroupMembershipService: GroupMembershipService {
    let client: SupabaseClient

    func join(groupID: UUID) async throws {
        try await client.rpc("join_group", params: ["p_group_id": groupID]).execute()
    }

    func leave(groupID: UUID) async throws {
        try await client.rpc("leave_group", params: ["p_group_id": groupID]).execute()
    }

    func members(groupID: UUID) async throws -> [Participant] {
        try await client.rpc("get_group_members", params: ["p_group_id": groupID]).execute().value
    }
}

struct MockGroupMembershipService: GroupMembershipService {
    let catalog: MockCatalogService
    let profiles: MockProfileService
    let onboarding: MockOnboardingService

    func join(groupID: UUID) async throws {
        guard catalog.groupRecords.contains(where: { $0.id == groupID }) else {
            throw AppError.unavailable("This group is unavailable.")
        }
        onboarding.setMembership(groupID: groupID, joined: true)
    }

    func leave(groupID: UUID) async throws {
        if catalog.groupRecords.contains(where: { $0.id == groupID && $0.createdBy == profiles.profile.id }) {
            throw AppError.unavailable("The group creator needs to stay an organizer.")
        }
        onboarding.setMembership(groupID: groupID, joined: false)
    }

    func members(groupID: UUID) async throws -> [Participant] {
        guard let group = catalog.groupRecords.first(where: { $0.id == groupID }),
              try await onboarding.preferences().groups.contains(groupID) else { return [] }
        let user = profiles.profile
        let organizer = catalog.seed.people.first { $0.id == group.createdBy }
        let members = [Participant(id: user.id, name: user.name, photoURL: user.photoURL, role: "member")]
        guard let organizer else { return members }
        return [Participant(id: organizer.id, name: organizer.name, photoURL: organizer.photoURL, role: "organizer")] + members
    }
}
