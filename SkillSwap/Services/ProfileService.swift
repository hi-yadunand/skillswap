import Foundation
import Supabase

@MainActor
protocol ProfileService {
    func currentProfile(userID: UUID) async throws -> Profile
}

struct LiveProfileService: ProfileService {
    let client: SupabaseClient

    func currentProfile(userID: UUID) async throws -> Profile {
        try await client.rpc("my_profile").single().execute().value
    }
}

final class MockProfileService: ProfileService {
    var profile: Profile

    init(profile: Profile) {
        self.profile = profile
    }

    func currentProfile(userID: UUID) async throws -> Profile {
        guard userID == profile.id else {
            throw AppError.unavailable("Your demo profile could not be found.")
        }
        return profile
    }
}
