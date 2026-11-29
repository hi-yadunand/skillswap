@MainActor
struct AppServices {
    let auth: any AuthService
    let profile: any ProfileService
    let catalog: any CatalogService
    let skills: any SkillService
    let onboarding: any OnboardingService
    let rsvps: any RsvpService
    let memberships: any GroupMembershipService
    let management: any EventManagementService
    let chat: any ChatService
    let safety: any CommunitySafetyService
    let reviews: any ReviewService
    let sessions: any SessionService
    let settings: any SettingsService

    static func live(config: Config) -> AppServices {
        let client = SupabaseConnection.make(config)
        return AppServices(
            auth: LiveAuthService(client: client),
            profile: LiveProfileService(client: client),
            catalog: LiveCatalogService(client: client),
            skills: LiveSkillService(client: client),
            onboarding: LiveOnboardingService(client: client),
            rsvps: LiveRsvpService(client: client),
            memberships: LiveGroupMembershipService(client: client),
            management: LiveEventManagementService(client: client),
            chat: LiveChatService(client: client),
            safety: LiveCommunitySafetyService(client: client),
            reviews: LiveReviewService(client: client),
            sessions: LiveSessionService(client: client),
            settings: LiveSettingsService(client: client)
        )
    }

    static func demo(seed: DemoSeed) -> AppServices {
        let profiles = MockProfileService(profile: seed.profile)
        let catalog = MockCatalogService(seed: seed)
        let onboarding = MockOnboardingService(profiles: profiles)
        let rsvps = MockRsvpService(catalog: catalog, profiles: profiles)
        let safety = MockCommunitySafetyService()
        let sessions = MockSessionService(catalog: catalog, profiles: profiles, safety: safety, ledger: rsvps)
        return AppServices(
            auth: MockAuthService(userID: seed.profile.id),
            profile: profiles,
            catalog: catalog,
            skills: MockSkillService(seed: seed),
            onboarding: onboarding,
            rsvps: rsvps,
            memberships: MockGroupMembershipService(catalog: catalog, profiles: profiles, onboarding: onboarding),
            management: MockEventManagementService(catalog: catalog, profiles: profiles, onboarding: onboarding, rsvps: rsvps),
            chat: MockChatService(catalog: catalog, profiles: profiles, onboarding: onboarding, rsvps: rsvps, safety: safety, sessions: sessions),
            safety: safety,
            reviews: MockReviewService(catalog: catalog, profiles: profiles, rsvps: rsvps, sessions: sessions),
            sessions: sessions,
            settings: MockSettingsService()
        )
    }
}
