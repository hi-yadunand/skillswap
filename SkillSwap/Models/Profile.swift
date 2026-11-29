import Foundation

struct Profile: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var city: String
    var bio: String
    var photoURL: URL?
    var isVerified: Bool
    var credits: Int
    var averageRating: Double
    var reviewCount: Int
    var onboardedAt: Date? = nil

    enum CodingKeys: String, CodingKey {
        case id, name, city, bio, credits
        case photoURL = "photo_url"
        case isVerified = "is_verified"
        case averageRating = "avg_rating"
        case reviewCount = "review_count"
        case onboardedAt = "onboarded_at"
    }
}
