import CryptoKit
import Foundation
import Supabase

@MainActor
protocol OnboardingService {
    func preferences() async throws -> OnboardingPreferences
    func save(_ draft: OnboardingDraft, profile: Profile) async throws -> Profile
}

struct LiveOnboardingService: OnboardingService {
    let client: SupabaseClient

    func save(_ draft: OnboardingDraft, profile: Profile) async throws -> Profile {
        var photoURL = profile.photoURL
        if let photo = draft.photo {
            let digest = SHA256.hash(data: photo).map { String(format: "%02x", $0) }.joined()
            let path = "\(profile.id.uuidString.lowercased())/\(digest).jpg"
            let bucket = client.storage.from("avatars")
            try await bucket.upload(path, data: photo, options: FileOptions(contentType: "image/jpeg", upsert: true))
            photoURL = try bucket.getPublicURL(path: path)
        }
        return try await persist(draft, photoURL: photoURL)
    }

    func preferences() async throws -> OnboardingPreferences {
        try await client.rpc("my_onboarding_preferences").execute().value
    }

    private func persist(_ draft: OnboardingDraft, photoURL: URL?) async throws -> Profile {
        try await client.rpc("save_onboarding", params: Parameters(draft: draft, photoURL: photoURL))
            .single().execute().value
    }

    private struct Parameters: Encodable {
        let p_name: String
        let p_city: String
        let p_bio: String?
        let p_photo_url: URL?
        let p_teaches: [String: String]
        let p_learns: [Int]
        let p_interests: [String]
        let p_availability: [Availability]
        let p_time_zone: String
        let p_groups: [UUID]

        init(draft: OnboardingDraft, photoURL: URL?) {
            p_name = draft.name
            p_city = draft.city
            p_bio = draft.bio
            p_photo_url = photoURL
            p_teaches = Dictionary(uniqueKeysWithValues: draft.teaches.map { (String($0.key), $0.value.rawValue) })
            p_learns = draft.learns.sorted()
            p_interests = draft.interests.map(\.rawValue).sorted()
            p_availability = draft.availability
            p_time_zone = TimeZone.current.identifier
            p_groups = Array(draft.groups)
        }

        enum CodingKeys: String, CodingKey {
            case p_name, p_city, p_bio, p_photo_url, p_teaches, p_learns, p_interests, p_availability, p_time_zone, p_groups
        }

        func encode(to encoder: Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(p_name, forKey: .p_name)
            try values.encode(p_city, forKey: .p_city)
            try values.encode(p_bio, forKey: .p_bio)
            try values.encode(p_photo_url, forKey: .p_photo_url)
            try values.encode(p_teaches, forKey: .p_teaches)
            try values.encode(p_learns, forKey: .p_learns)
            try values.encode(p_interests, forKey: .p_interests)
            try values.encode(p_availability, forKey: .p_availability)
            try values.encode(p_time_zone, forKey: .p_time_zone)
            try values.encode(p_groups, forKey: .p_groups)
        }
    }
}

final class MockOnboardingService: OnboardingService {
    let profiles: MockProfileService
    private var storedPreferences = OnboardingPreferences()

    init(profiles: MockProfileService) {
        self.profiles = profiles
    }

    func preferences() async throws -> OnboardingPreferences { storedPreferences }

    func setMembership(groupID: UUID, joined: Bool) {
        if joined {
            storedPreferences.groups.insert(groupID)
        } else {
            storedPreferences.groups.remove(groupID)
        }
    }

    func save(_ draft: OnboardingDraft, profile: Profile) async throws -> Profile {
        var profile = profile
        profile.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.city = draft.city.trimmingCharacters(in: .whitespacesAndNewlines)
        if let bio = draft.bio { profile.bio = bio.trimmed }
        if profile.onboardedAt == nil { profile.onboardedAt = .now }
        storedPreferences.teaches = draft.teaches
        storedPreferences.learns = draft.learns
        storedPreferences.interests = draft.interests
        storedPreferences.availability = draft.availability
        storedPreferences.groups.formUnion(draft.groups)
        profiles.profile = profile
        return profile
    }
}
