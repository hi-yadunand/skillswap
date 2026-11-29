import Foundation
import Observation

@MainActor
@Observable
final class AppState {
    private(set) var profile: Profile?
    private(set) var events: [Event] = []
    private(set) var groups: [Group] = []
    private(set) var isDemo = false
    private(set) var isBusy = false
    private(set) var notice: String?
    var presentedError: AppError?

    private let live: Services?
    private var active: Services?
    private var started = false

    var isConfigured: Bool { live != nil }

    init(config: Config? = Config.load()) {
        if let config {
            let client = SupabaseConnection.make(config)
            let services = Services(
                auth: LiveAuthService(client: client),
                profile: LiveProfileService(client: client),
                catalog: LiveCatalogService(client: client)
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
            let services = Services(
                auth: MockAuthService(userID: seed.profile.id),
                profile: MockProfileService(profile: seed.profile),
                catalog: MockCatalogService(seed: seed)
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
            try await self.loadCatalog(using: active.catalog)
        }
    }

    func signOut() async {
        guard let active else { return }
        await perform("Couldn’t sign out. Please try again.") {
            try await active.auth.signOut()
            self.active = self.live
            self.profile = nil
            self.events = []
            self.groups = []
            self.isDemo = false
            self.notice = nil
        }
    }

    private func openProfile(id: UUID, services: Services) async throws {
        let profile = try await services.profile.currentProfile(userID: id)
        self.profile = profile
        do {
            try await loadCatalog(using: services.catalog)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            presentedError = .operationFailed("Couldn’t load events and groups. Pull to refresh and try again.")
        }
    }

    private func loadCatalog(using service: CatalogService) async throws {
        async let loadedEvents = service.events()
        async let loadedGroups = service.groups()
        let catalog = try await (loadedEvents, loadedGroups)
        events = catalog.0
        groups = catalog.1
    }

    private func perform(_ fallback: String, action: () async throws -> Void) async {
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

    private struct Services {
        let auth: any AuthService
        let profile: any ProfileService
        let catalog: any CatalogService
    }
}
