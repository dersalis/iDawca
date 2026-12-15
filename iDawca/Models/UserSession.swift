import Foundation

/// Lokalna reprezentacja sesji. Nie zawiera hasła użytkownika.
nonisolated struct UserSession: Codable, Sendable {
    let username: String
    let token: String
    let roles: [String]
    let expirationDate: Date

    init(response: LoginResponse, now: Date = .now) throws {
        guard !response.username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !response.token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AuthenticationError.invalidResponse
        }
        guard response.expirationDate > now else {
            throw AuthenticationError.sessionExpired
        }
        username = response.username
        token = response.token
        roles = response.roles
        expirationDate = response.expirationDate
    }

    /// Lokalna kontrola czasu nie potwierdza ważności sesji na serwerze.
    func isExpired(at date: Date = .now) -> Bool {
        date >= expirationDate
    }

    func remainingTime(at date: Date = .now) -> TimeInterval {
        max(0, expirationDate.timeIntervalSince(date))
    }
}
