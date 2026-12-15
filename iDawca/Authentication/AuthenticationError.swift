import Foundation

/// Błędy domenowe. Mapowanie odpowiedzi HTTP nastąpi w warstwie sieciowej.
nonisolated enum AuthenticationError: LocalizedError, Equatable, Sendable {
    case missingCredentials
    case invalidCredentials
    case invalidResponse
    case sessionExpired
    case noConnection
    case timeout
    case serverUnavailable
    case accessDenied
    case rateLimited
    case secureStorageFailed
    case unexpected

    var errorDescription: String? {
        switch self {
        case .missingCredentials: "Wprowadź login i hasło."
        case .invalidCredentials: "Nieprawidłowy login lub hasło."
        case .invalidResponse: "Portal zwrócił nieprawidłową odpowiedź."
        case .sessionExpired: "Sesja wygasła. Zaloguj się ponownie."
        case .noConnection: "Brak połączenia z internetem."
        case .timeout: "Przekroczono czas oczekiwania na odpowiedź portalu."
        case .serverUnavailable: "Portal jest chwilowo niedostępny."
        case .accessDenied: "Brak uprawnień do wykonania tej operacji."
        case .rateLimited: "Zbyt wiele prób. Spróbuj ponownie później."
        case .secureStorageFailed: "Nie udało się bezpiecznie zapisać lub odczytać sesji."
        case .unexpected: "Wystąpił nieoczekiwany błąd."
        }
    }
}
