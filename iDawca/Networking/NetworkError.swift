import Foundation

/// Błędy transportu i protokołu, bez przechowywania treści odpowiedzi.
nonisolated enum NetworkError: LocalizedError, Equatable, Sendable {
    case invalidResponse
    case invalidContentType
    case encodingFailed
    case decodingFailed
    case noConnection
    case timeout
    case secureConnectionFailed
    case redirectRejected
    case loginBadCredentials
    case httpStatus(Int)
    case transportFailure

    var errorDescription: String? {
        switch self {
        case .invalidResponse, .invalidContentType, .decodingFailed:
            "Portal zwrócił nieprawidłową odpowiedź."
        case .encodingFailed: "Nie udało się przygotować żądania."
        case .noConnection: "Brak połączenia z portalem."
        case .timeout: "Przekroczono czas oczekiwania na odpowiedź portalu."
        case .secureConnectionFailed: "Nie udało się ustanowić bezpiecznego połączenia."
        case .redirectRejected: "Portal zwrócił nieoczekiwane przekierowanie."
        case .loginBadCredentials: "Nieprawidłowy login lub hasło."
        case .httpStatus(let code): "Portal zwrócił błąd HTTP (\(code))."
        case .transportFailure: "Wystąpił błąd komunikacji z portalem."
        }
    }
}
