import AuthenticationServices
import CryptoKit
import SwiftUI

struct AuthView: View {
    let state: AppState
    @State private var isSigningUp = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var appleNonce: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Label("SkillSwap", systemImage: "person.2.wave.2")
                    .font(Theme.Typography.sectionTitle)
                    .foregroundStyle(Theme.Colors.brandPrimary)
                Text("Learn by sharing what you know")
                    .font(Theme.Typography.screenTitle)
                    .foregroundStyle(Theme.Colors.brandDeep)
                    .accessibilityAddTraits(.isHeader)
                Text("Find a skill group, meet people nearby, and trade time for learning.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)

                if state.isConfigured {
                    credentialsForm
                } else {
                    Text("Supabase setup is pending. You can explore sample groups and events in Demo mode.")
                        .font(Theme.Typography.meta)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                PrimaryButton(title: "Enter Demo mode") {
                    Task { await state.startDemo() }
                }
                .accessibilityIdentifier("enterDemo")
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.Colors.background)
        .disabled(state.isBusy)
        .overlay {
            if state.isBusy {
                ProgressView().accessibilityLabel("Loading SkillSwap")
            }
        }
    }

    private var credentialsForm: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            if isSigningUp {
                TextField("Name", text: $name)
                    .textContentType(.name)
                    .accessibilityLabel("Name")
            }
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel("Email")
            SecureField("Password", text: $password)
                .textContentType(isSigningUp ? .newPassword : .password)
                .accessibilityLabel("Password")
            PrimaryButton(title: isSigningUp ? "Create account" : "Log in") {
                Task { await state.authenticate(email: email, password: password, name: isSigningUp ? name : nil) }
            }
            SignInWithAppleButton(.continue, onRequest: prepareAppleRequest, onCompletion: finishAppleRequest)
                .frame(height: Theme.Size.button)
                .accessibilityLabel("Continue with Apple")
            Button(isSigningUp ? "Already have an account? Log in" : "New to SkillSwap? Create an account") {
                isSigningUp.toggle()
            }
            .font(Theme.Typography.meta)
            .frame(minHeight: Theme.Size.control)
            if let notice = state.notice {
                Text(notice).font(Theme.Typography.meta)
            }
        }
        .textFieldStyle(.roundedBorder)
    }

    private func prepareAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = UUID().uuidString + UUID().uuidString
        appleNonce = nonce
        request.nonce = SHA256.hash(data: Data(nonce.utf8)).map { String(format: "%02x", $0) }.joined()
        request.requestedScopes = [.fullName, .email]
    }

    private func finishAppleRequest(_ result: Result<ASAuthorization, Error>) {
        let nonce = appleNonce
        appleNonce = nil
        if case .failure(let error) = result, (error as? ASAuthorizationError)?.code == .canceled {
            return
        }
        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let identity = credential.identityToken,
              let token = String(data: identity, encoding: .utf8), let nonce else {
            state.presentedError = .invalidAppleCredential
            return
        }
        Task { await state.signInWithApple(token: token, nonce: nonce) }
    }
}
