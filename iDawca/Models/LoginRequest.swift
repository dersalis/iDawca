import Foundation

/// Dane wysyłane do endpointu POST /api/auth/login.
struct LoginRequest: Encodable, Sendable {
    let username: String
    let password: String
}
