import Foundation

/// Dane wysyłane do endpointu POST /api/auth/login.
nonisolated struct LoginRequest: Encodable, Sendable {
    let username: String
    let password: String
}
