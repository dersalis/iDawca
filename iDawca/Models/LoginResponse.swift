import Foundation

/// Odpowiedź API po poprawnym logowaniu.
nonisolated struct LoginResponse: Decodable, Sendable {
    let username: String
    let token: String
    let roles: [String]
    let expired: Int64

    /// Serwer zwraca czas Unix w milisekundach.
    var expirationDate: Date {
        Date(timeIntervalSince1970: Double(expired) / 1_000)
    }

    var isExpired: Bool { Date() >= expirationDate }
}
