import Foundation

struct Participant: Decodable, Identifiable {
    let id: UUID
    let name: String
    let photoURL: URL?
    let role: String?

    enum CodingKeys: String, CodingKey {
        case id, name, role
        case photoURL = "photo_url"
    }
}
