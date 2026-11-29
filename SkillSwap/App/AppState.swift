import Foundation
import Observation

@MainActor
@Observable
final class AppState {
    var profile: Profile?
    private(set) var events: [Event] = []
    private(set) var groups: [Group] = []
    private(set) var skills: [Skill] = []
    private(set) var people: [PublicProfile] = []
    private(set) var recommendedEvents: [Event] = []
    private(set) var recommendedGroups: [Group] = []
    var onboardingPreferences = OnboardingPreferences()
    private(set) var demoPhoto: Data?
    var demoCovers: [UUID: Data] = [:]
    private(set) var isDemo = false
    private(set) var isBusy = false
    private(set) var notice: String?
    var rsvps: [Rsvp] = []
    var blockedIDs: Set<UUID> = []
    var chatReadAt: [String: Date] = [:]
    let notifications: any NotificationService
    var presentedError: AppError?

    private let live: Services?
    private(set) var active: Services?
    private var started = false

    var isConfigured: Bool { live != nil }
    var learnedSkillIDs: Set<Int> { onboardingPreferences.learns }
    var joinedGroupIDs: Set<UUID> { onboardingPreferences.groups }

    init(config: Config? = Config.load(), notifications: (any NotificationService)? = nil) {
        self.notifications = notifications ?? MockNotificationService()
        if let config {
            let client = SupabaseConnection.make(config)
            let services = Services(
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
                reviews: LiveReviewService(client: client)
            )
            live = services
            active = services
        } else {
            live = nil
        }
    }

    func start(arguments: [String] = ProcessInfo.processInfo.arguments) async {
        guard !started else { return }
        started = true
        if arguments.contains("--demo") {
            await startDemo()
        } else if let services = live {
            await perform("Couldn’t restore your session. Please sign in again.") {
                if let id = try await services.auth.restoreUser() {
                    try await self.openProfile(id: id, services: services)
                }
            }
        }
    }

    func startDemo() async {
        await perform("Couldn’t open Demo mode. Please try again.") {
            let seed = DemoSeed()
            let profiles = MockProfileService(profile: seed.profile)
            let catalog = MockCatalogService(seed: seed)
            let onboarding = MockOnboardingService(profiles: profiles)
            let rsvps = MockRsvpService(catalog: catalog, profiles: profiles)
            let safety = MockCommunitySafetyService()
            let services = Services(
                auth: MockAuthService(userID: seed.profile.id),
                profile: profiles,
                catalog: catalog,
                skills: MockSkillService(),
                onboarding: onboarding,
                rsvps: rsvps,
                memberships: MockGroupMembershipService(catalog: catalog, profiles: profiles, onboarding: onboarding),
                management: MockEventManagementService(catalog: catalog, profiles: profiles, onboarding: onboarding, rsvps: rsvps),
                chat: MockChatService(catalog: catalog, profiles: profiles, onboarding: onboarding, rsvps: rsvps, safety: safety),
                safety: safety,
                reviews: MockReviewService(catalog: catalog, profiles: profiles, rsvps: rsvps)
            )
            try await self.openProfile(id: seed.profile.id, services: services)
            self.active = services
            self.isDemo = true
        }
    }

    func authenticate(email: String, password: String, name: String?) async {
        guard let services = live else { return }
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard email.contains("@"), password.count >= 6 else {
            presentedError = .invalidCredentials
            return
        }
        if let name, name.isEmpty {
            presentedError = .operationFailed("Enter your name to create an account.")
            return
        }
        await perform("Couldn’t sign you in. Check your details and try again.") {
            self.notice = nil
            let id: UUID?
            if let name {
                id = try await services.auth.signUp(email: email, password: password, name: name)
            } else {
                id = try await services.auth.signIn(email: email, password: password)
            }
            if let id {
                try await self.openProfile(id: id, services: services)
            } else {
                self.notice = "Check your email to confirm your account, then return here to sign in."
            }
        }
    }

    func signInWithApple(token: String, nonce: String) async {
        guard let services = live else { return }
        await perform("Couldn’t sign in with Apple. Please try again.") {
            let id = try await services.auth.signInWithApple(token: token, nonce: nonce)
            try await self.openProfile(id: id, services: services)
        }
    }

    func refreshCatalog() async {
        guard let active else { return }
        await perform("Couldn’t refresh the catalog. Please try again.") {
            let previous = self.rsvps
            self.blockedIDs = try await active.safety.blockedPeople()
            self.rsvps = try await active.rsvps.entries()
            self.onboardingPreferences = try await active.onboarding.preferences()
            if let userID = self.profile?.id {
                self.profile = try await active.profile.currentProfile(userID: userID)
            }
            try await self.loadCatalog(using: active.catalog, profile: self.profile)
            try await self.syncReminders(previous: previous)
        }
    }

    func loadSkills() async {
        guard let active, skills.isEmpty else { return }
        await perform("Couldn’t load skills. Please try again.") {
            self.skills = try await active.skills.skills()
        }
    }

    func finishOnboarding(_ draft: OnboardingDraft) async -> Bool {
        guard let active, let profile, draft.isValid else { return false }
        var saved = false
        await perform("Couldn’t save your profile. Please try again.") {
            self.profile = try await active.onboarding.save(draft, profile: profile)
            let newGroups = draft.groups.subtracting(self.joinedGroupIDs)
            self.onboardingPreferences = OnboardingPreferences(
                teaches: draft.teaches, learns: draft.learns, interests: draft.interests,
                availability: draft.availability, groups: self.joinedGroupIDs.union(draft.groups)
            )
            if self.isDemo {
                self.demoPhoto = draft.photo ?? self.demoPhoto
                for index in self.groups.indices where newGroups.contains(self.groups[index].id) {
                    self.groups[index].memberCount += 1
                }
            }
            saved = true
            if self.isDemo {
                try await self.loadRecommendations(using: active.catalog, profile: self.profile)
            } else {
                try await self.loadCatalog(using: active.catalog, profile: self.profile)
            }
        }
        return saved
    }

    func signOut() async {
        guard let active else { return }
        await perform("Couldn’t sign out. Please try again.") {
            try await active.auth.signOut()
            self.active = self.live
            self.profile = nil
            self.events = []
            self.groups = []
            self.skills = []
            self.people = []
            self.recommendedEvents = []
            self.recommendedGroups = []
            self.onboardingPreferences = OnboardingPreferences()
            self.demoPhoto = nil
            self.demoCovers = [:]
            self.isDemo = false
            self.notice = nil
            for entry in self.rsvps { self.notifications.remove(for: entry.eventID) }
            self.rsvps = []
            self.blockedIDs = []
            self.chatReadAt = [:]
        }
    }

    private func openProfile(id: UUID, services: Services) async throws {
        let profile = try await services.profile.currentProfile(userID: id)
        do {
            blockedIDs = try await services.safety.blockedPeople()
            if profile.onboardedAt != nil {
                onboardingPreferences = try await services.onboarding.preferences()
            }
            try await loadCatalog(using: services.catalog, profile: profile)
            rsvps = try await services.rsvps.entries()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            presentedError = .operationFailed("Couldn’t load events and groups. Pull to refresh and try again.")
        }
        self.profile = profile
    }

    func loadCatalog(using service: CatalogService, profile: Profile?) async throws {
        async let loadedEvents = service.events()
        async let loadedGroups = service.groups()
        async let loadedPeople = service.people()
        let catalog = try await (loadedEvents, loadedGroups, loadedPeople)
        events = catalog.0
        groups = catalog.1.map { group in
            var group = group
            if isDemo && joinedGroupIDs.contains(group.id) { group.memberCount += 1 }
            return group
        }
        people = catalog.2.filter { $0.id != profile?.id }
        if profile?.onboardedAt != nil {
            try await loadRecommendations(using: service, profile: profile)
        }
    }

    private func loadRecommendations(using service: CatalogService, profile: Profile?) async throws {
        let ranking = CatalogRanking(
            city: profile?.city ?? "", preferences: onboardingPreferences, groups: discoverableGroups, people: people
        )
        let recommended = try await service.recommendations(ranking: ranking, events: discoverableEvents)
        recommendedEvents = recommended.events
        recommendedGroups = recommended.groups
    }

    func perform(_ fallback: String, action: () async throws -> Void) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await action()
        } catch is CancellationError {
            return
        } catch {
            presentedError = error as? AppError ?? .operationFailed(fallback)
        }
    }

    struct Services {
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
    }
}
