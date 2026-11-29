import Foundation

struct PublicProfile: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let city: String
    let bio: String
    let photoURL: URL?
    let isVerified: Bool
    let averageRating: Double
    let reviewCount: Int

    enum CodingKeys: String, CodingKey {
        case id, name, city, bio
        case photoURL = "photo_url"
        case isVerified = "is_verified"
        case averageRating = "avg_rating"
        case reviewCount = "review_count"
    }
}
