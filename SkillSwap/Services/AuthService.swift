import Foundation
import Supabase

@MainActor
protocol AuthService {
    func restoreUser() async throws -> UUID?
    func signIn(email: String, password: String) async throws -> UUID
    func signUp(email: String, password: String, name: String) async throws -> UUID?
    func signInWithApple(token: String, nonce: String) async throws -> UUID
    func signOut() async throws
}

struct LiveAuthService: AuthService {
    let client: SupabaseClient

    func restoreUser() async throws -> UUID? {
        guard client.auth.currentSession != nil else { return nil }
        return try await client.auth.session.user.id
    }

    func signIn(email: String, password: String) async throws -> UUID {
        try await client.auth.signIn(email: email, password: password).user.id
    }

    func signUp(email: String, password: String, name: String) async throws -> UUID? {
        let response = try await client.auth.signUp(
            email: email, password: password, data: ["name": .string(name)]
        )
        return response.session?.user.id
    }

    func signInWithApple(token: String, nonce: String) async throws -> UUID {
        try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: token, nonce: nonce)
        ).user.id
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }
}

final class MockAuthService: AuthService {
    let userID: UUID
    private var signedIn: Bool

    init(userID: UUID, signedIn: Bool = true) {
        self.userID = userID
        self.signedIn = signedIn
    }

    func restoreUser() async throws -> UUID? { signedIn ? userID : nil }

    func signIn(email: String, password: String) async throws -> UUID {
        signedIn = true
        return userID
    }

    func signUp(email: String, password: String, name: String) async throws -> UUID? {
        signedIn = true
        return userID
    }

    func signInWithApple(token: String, nonce: String) async throws -> UUID {
        signedIn = true
        return userID
    }

    func signOut() async throws {
        signedIn = false
    }
}
