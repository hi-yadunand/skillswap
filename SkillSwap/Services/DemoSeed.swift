import Foundation

struct DemoSeed {
    let profile: Profile
    let groups: [Group]
    let events: [Event]

    init(now: Date = .now) {
        let userID = UUID()
        let hostID = UUID()
        profile = Profile(
            id: userID, name: "Ananya Rao", city: "Bangalore",
            bio: "Learning guitar and sharing what I know about design.",
            photoURL: nil, isVerified: false, credits: 3, averageRating: 0, reviewCount: 0
        )
        groups = [
            Group(
                id: UUID(), name: "Bangalore Guitar Circle",
                description: "Bring your guitar and learn songs with other beginners.",
                skillID: 1, category: .music, city: "Bangalore", coverURL: nil,
                isOnline: false, createdBy: hostID, memberCount: 24
            ),
            Group(
                id: UUID(), name: "Design After Class",
                description: "Practice design together and share feedback on your work.",
                skillID: 2, category: .design, city: "Bangalore", coverURL: nil,
                isOnline: true, createdBy: hostID, memberCount: 18
            ),
            Group(
                id: UUID(), name: "Python Beginners Koramangala",
                description: "Work through small projects with other new programmers.",
                skillID: 3, category: .coding, city: "Bangalore", coverURL: nil,
                isOnline: false, createdBy: hostID, memberCount: 32
            )
        ]
        events = [
            Self.event(
                group: groups[0], title: "Beginner Guitar Jam", venue: "Cubbon Park",
                date: now.addingTimeInterval(86_400), capacity: 12, going: 9
            ),
            Self.event(
                group: groups[1], title: "Intro to Figma", venue: nil,
                date: now.addingTimeInterval(172_800), capacity: 10, going: 7
            ),
            Self.event(
                group: groups[2], title: "Build your first Python script", venue: "Koramangala",
                date: now.addingTimeInterval(259_200), capacity: 8, going: 8
            )
        ]
    }

    private static func event(
        group: Group, title: String, venue: String?, date: Date, capacity: Int, going: Int
    ) -> Event {
        let id = UUID()
        return Event(
            id: id, groupID: group.id, hostID: group.createdBy, skillID: group.skillID,
            title: title, description: group.description, coverURL: nil,
            mode: venue == nil ? .online : .inPerson, venueName: venue, address: nil,
            lat: nil, lng: nil,
            meetingLink: venue == nil ? URL(string: "https://meet.jit.si/SkillSwap-\(id)") : nil,
            startsAt: date, durationMinutes: 60, capacity: capacity,
            creditCost: 1, attendeeCount: going, status: .scheduled
        )
    }
}
