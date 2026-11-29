import Foundation

extension AppState {
    func publicSkills(for personID: UUID) async -> [UserSkill] {
        guard let active else { return [] }
        do {
            return try await active.skills.preferenceList(for: personID)
        } catch is CancellationError {
            return []
        } catch {
            presentedError = .operationFailed("Couldn’t load this member’s skills.")
            return []
        }
    }

    func category(for event: Event) -> SkillCategory {
        skills.first { $0.id == event.skillID }?.category
            ?? groups.first { $0.id == event.groupID }?.category ?? .academics
    }

    func skillName(for id: Int) -> String { skills.first { $0.id == id }?.name ?? "" }
    func person(_ id: UUID) -> PublicProfile? { people.first { $0.id == id } }

    func city(for event: Event) -> String? {
        if let group = groups.first(where: { $0.id == event.groupID }) { return group.city }
        if event.hostID == profile?.id { return profile?.city }
        return person(event.hostID)?.city
    }

    var discoverableEvents: [Event] { events.filter { !blockedIDs.contains($0.hostID) } }
    var discoverableGroups: [Group] { groups.filter { !blockedIDs.contains($0.createdBy) } }

    var futureEvents: [Event] {
        events.filter { $0.status == .scheduled && $0.startsAt > .now }
            .sorted { $0.startsAt < $1.startsAt }
    }
}
