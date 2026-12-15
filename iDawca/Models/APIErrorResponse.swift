import Foundation

/// Odpowiedź błędu API. Nie zapisujemy ani nie logujemy jej treści.
nonisolated struct APIErrorResponse: Decodable, Sendable {
    let status: String?
    let message: String?
    let errors: [String]?
}
