import Foundation

struct DemoSeed {
    let profile: Profile
    let groups: [Group]
    let events: [Event]
    let people: [PublicProfile]

    private static let skillCategories: [(SkillCategory, String)] = [
        (.music, "Guitar,Keyboard,Drums,Singing,Ukulele,Music Production"),
        (.design, "Figma,Illustration,UI Design,Motion Design,Typography,Interior Design"),
        (.coding, "Python,Web Development,Swift,Java,SQL,Git"),
        (.cooking, "Indian Cooking,Baking,Meal Prep,Coffee,Vegetarian Cooking,Fermentation"),
        (.languages, "Spoken English,Hindi,Kannada,Tamil,Spanish,French"),
        (.fitness, "Yoga,Running,Strength Training,Mobility,Dance,Badminton"),
        (.academics, "Chess,Math Tutoring,Physics,Statistics,Study Skills,Essay Writing"),
        (.photography, "Photography,Portraits,Street Photography,Video Editing,Lighting,Mobile Photography"),
        (.business, "Excel,Public Speaking,Marketing,Product Management,Interview Skills,Bookkeeping"),
        (.crafts, "Knitting,Crochet,Origami,Pottery,Sewing,Woodworking")
    ]

    static let skills = skillCategories.reduce(into: [Skill]()) { skills, row in
        for name in row.1.split(separator: ",") {
            skills.append(Skill(id: skills.count + 1, name: String(name), category: row.0))
        }
    }

    init(now: Date = .now) {
        profile = Profile(
            id: UUID(), name: "Ananya Rao", city: "Bangalore",
            bio: "Learning guitar and sharing what I know about design.",
            photoURL: nil, isVerified: false, credits: 3, averageRating: 0, reviewCount: 0
        )
        groups = [
            Self.group("Bangalore Guitar Circle", "Bring your guitar and learn songs with other beginners.", 1, .music, 24),
            Self.group("Design After Class", "Practice design together and share feedback on your work.", 7, .design, 18, online: true),
            Self.group("Python Beginners Koramangala", "Work through small projects with other programmers.", 13, .coding, 32),
            Self.group("Spoken English Practice Club", "Practice conversation through short activities.", 25, .languages, 19, online: true),
            Self.group("Weekend Chess", "Play friendly games and share one move you learned.", 37, .academics, 28),
            Self.group("Bangalore Yoga Circle", "Learn a routine you can keep up at home.", 31, .fitness, 14),
            Self.group("The Bangalore Photo Walk", "Walk through the city and try a new way of seeing it.", 43, .photography, 21),
            Self.group("Public Speaking Practice", "Build confidence with short talks and useful feedback.", 50, .business, 16, online: true)
        ]
        let names = ["Mira Menon", "Kavya Rao", "Rohan Shetty", "Priya Nair",
                     "Aarav Shah", "Meera Iyer", "Nikhil Das", "Diya Singh"]
        people = zip(groups, names).map { group, name in
            PublicProfile(
                id: group.createdBy, name: name, city: group.city, bio: group.description,
                photoURL: nil, isVerified: false, averageRating: 4.7, reviewCount: 9
            )
        }
        var fixtures = [
            Self.event(groups[0], "Beginner Guitar Jam", "Cubbon Park", now, days: 1, capacity: 12, going: 9),
            Self.event(groups[1], "Intro to Figma", nil, now, days: 2, capacity: 10, going: 7),
            Self.event(groups[2], "Build your first Python script", "Koramangala", now, days: 3, capacity: 8, going: 8),
            Self.event(groups[3], "Conversation over coffee", nil, now, days: 4),
            Self.event(groups[4], "Chess for new players", "Jayanagar", now, days: 5),
            Self.event(groups[5], "Sunday yoga basics", "Indiranagar", now, days: 6),
            Self.event(groups[6], "Street photography walk", "Malleswaram", now, days: 7),
            Self.event(groups[7], "Two-minute talks", nil, now, days: 8),
            Self.event(groups[0], "Play your first song", "JP Nagar", now, days: 10),
            Self.event(groups[1], "Portfolio feedback", nil, now, days: 12),
            Self.event(groups[2], "Python starter night", "Koramangala", now, days: -3),
            Self.event(groups[4], "Learn chess openings", "Jayanagar", now, days: -7)
        ]
        if let index = fixtures.firstIndex(where: { $0.title == "Python starter night" }) {
            fixtures[index].groupID = nil
            fixtures[index].hostID = profile.id
            fixtures[index].status = .scheduled
        }
        events = fixtures
    }

    private static func group(
        _ name: String, _ description: String, _ skillID: Int, _ category: SkillCategory,
        _ members: Int, online: Bool = false
    ) -> Group {
        Group(
            id: UUID(), name: name, description: description, skillID: skillID, category: category,
            city: "Bangalore", coverURL: nil, isOnline: online, createdBy: UUID(), memberCount: members
        )
    }

    static func location(for address: String) -> Coordinate? {
        let pins: [(String, Double, Double)] = [
            ("Cubbon Park", 12.9763, 77.5929), ("Koramangala", 12.9352, 77.6245),
            ("Jayanagar", 12.9250, 77.5938), ("Indiranagar", 12.9784, 77.6408),
            ("Malleswaram", 13.0020, 77.5647), ("JP Nagar", 12.9063, 77.5857)
        ]
        guard let pin = pins.first(where: { address.localizedCaseInsensitiveContains($0.0) }) else { return nil }
        return Coordinate(latitude: pin.1, longitude: pin.2)
    }

    private static func event(
        _ group: Group, _ title: String, _ venue: String?, _ now: Date,
        days: Int, capacity: Int = 12, going: Int = 4
    ) -> Event {
        let id = UUID()
        let start = Calendar.current.date(byAdding: .day, value: days, to: now) ?? now
        let coordinate = venue.flatMap { location(for: $0) }
        return Event(
            id: id, groupID: group.id, hostID: group.createdBy, skillID: group.skillID,
            title: title, description: group.description, coverURL: nil,
            mode: venue == nil ? .online : .inPerson, venueName: venue, address: nil,
            lat: coordinate?.latitude, lng: coordinate?.longitude,
            meetingLink: venue == nil ? URL(string: "https://meet.jit.si/SkillSwap-\(id)") : nil,
            startsAt: start, durationMinutes: 60, capacity: capacity,
            creditCost: 1, attendeeCount: going, status: days < 0 ? .completed : .scheduled
        )
    }
}
