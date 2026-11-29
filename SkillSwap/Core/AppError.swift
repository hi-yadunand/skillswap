import Foundation

enum AppError: LocalizedError {
    case invalidCredentials
    case invalidAppleCredential
    case unavailable(String)
    case operationFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            "Enter a valid email address and a password with at least six characters."
        case .invalidAppleCredential:
            "Apple sign-in could not be completed. Please try again."
        case .unavailable(let message), .operationFailed(let message):
            message
        }
    }
}
