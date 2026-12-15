import Foundation

/// Usługa logowania. Nie przechowuje hasła ani sesji i nie zarządza widokami.
actor AuthenticationService {
    private let client: EDawcaClient

    init(client: EDawcaClient = EDawcaClient()) {
        self.client = client
    }

    /// Wysyła dane do portalu i tworzy lokalnie sprawdzoną sesję.
    /// Decyzja o zapamiętaniu sesji należy do przyszłego SessionManager.
    func login(username: String, password: String) async throws -> UserSession {
        try Task.checkCancellation()
        let normalizedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedUsername.isEmpty, !password.isEmpty else {
            throw AuthenticationError.missingCredentials
        }

        // Hasło przekazujemy bez modyfikacji, również gdy zawiera spacje.
        let credentials = LoginRequest(username: normalizedUsername, password: password)
        do {
            let response = try await client.login(credentials)
            try Task.checkCancellation()
            return try UserSession(response: response)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as AuthenticationError {
            throw error
        } catch let error as NetworkError {
            try Task.checkCancellation()
            throw mapNetworkError(error)
        } catch {
            try Task.checkCancellation()
            throw AuthenticationError.unexpected
        }
    }

    /// Mapowanie potwierdzonego błędu logowania oraz standardowych kodów HTTP.
    private func mapNetworkError(_ error: NetworkError) -> AuthenticationError {
        switch error {
        case .loginBadCredentials:
            return .invalidCredentials
        case .noConnection:
            return .noConnection
        case .timeout:
            return .timeout
        case .invalidResponse, .invalidContentType, .decodingFailed, .redirectRejected:
            return .invalidResponse
        case .httpStatus(let status):
            switch status {
            case 401: return .invalidCredentials
            case 403: return .accessDenied
            case 429: return .rateLimited
            case 500...599: return .serverUnavailable
            default: return .unexpected
            }
        case .encodingFailed, .secureConnectionFailed, .transportFailure:
            return .unexpected
        }
    }
}
