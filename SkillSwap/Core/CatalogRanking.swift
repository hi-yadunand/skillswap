import Foundation

struct CatalogRanking {
    let city: String
    let preferences: OnboardingPreferences
    let groups: [Group]
    let people: [PublicProfile]

    func recommendedEvents(from events: [Event], now: Date = .now) -> [Event] {
        let locations = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.city) })
        let hosts = Dictionary(uniqueKeysWithValues: people.map { ($0.id, $0) })
        return events.filter { $0.status == .scheduled && $0.startsAt > now && $0.spotsLeft > 0 }.sorted {
            func priority(_ event: Event) -> (Int, Int, Date, Double, Int, String) {
                let eventCity = event.groupID.flatMap { locations[$0] } ?? hosts[event.hostID]?.city
                let nearby = event.mode == .online || eventCity.map(matchesCity) == true
                let joined = event.groupID.map(preferences.groups.contains) ?? false
                return (
                    preferences.learns.contains(event.skillID) ? 0 : 1, nearby ? 0 : 1, event.startsAt,
                    -(hosts[event.hostID]?.averageRating ?? 0), joined ? 0 : 1, event.title
                )
            }
            return priority($0) < priority($1)
        }
    }

    func recommendedGroups() -> [Group] {
        let relevant = preferences.learns.union(preferences.teaches.keys)
        return groups.filter { !preferences.groups.contains($0.id) }.sorted {
            func priority(_ group: Group) -> (Int, Int, Int, String) {
                (relevant.contains(group.skillID) ? 0 : 1, matchesCity(group.city) ? 0 : 1, -group.memberCount, group.name)
            }
            return priority($0) < priority($1)
        }
    }

    private func matchesCity(_ other: String) -> Bool {
        !city.isEmpty && city.caseInsensitiveCompare(other) == .orderedSame
    }
}
