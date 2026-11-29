import SwiftUI

struct PublicProfileView: View {
    let profile: PublicProfile

    var body: some View {
        List {
            AvatarView(name: profile.name, url: profile.photoURL)
            if !profile.city.isEmpty { Text(profile.city) }
            if !profile.bio.isEmpty { Text(profile.bio) }
            if profile.reviewCount > 0 {
                Label(
                    "\(profile.averageRating.formatted(.number.precision(.fractionLength(1)))) from \(profile.reviewCount) reviews",
                    systemImage: "star"
                )
            }
        }
        .navigationTitle(profile.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
