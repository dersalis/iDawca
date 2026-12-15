import Foundation

/// Łączy transport z aktualną sesją; nie udostępnia odpowiedzi ze starej sesji.
@MainActor
final class AuthorizedClient {
    private let client: EDawcaClient
    private let manager: SessionManager

    init(manager: SessionManager, client: EDawcaClient = EDawcaClient()) {
        self.manager = manager
        self.client = client
    }

    func get<Response: Decodable & Sendable>(
        _ endpoint: ProtectedEndpoint, as type: Response.Type
    ) async throws -> Response {
        let context = try manager.authorizationContext()
        do {
            let response = try await client.authorizedGET(endpoint, token: context.token, as: type)
            try Task.checkCancellation()
            let current = try manager.authorizationContext()
            guard current.sessionID == context.sessionID else { throw CancellationError() }
            return response
        } catch NetworkError.httpStatus(401) {
            try Task.checkCancellation()
            guard manager.sessionID == context.sessionID else { throw CancellationError() }
            manager.invalidateSession(ifMatching: context.sessionID)
            throw AuthenticationError.sessionExpired
        }
    }

    /// Walidator wymaga modelu odpowiedzi zgodnego z rzeczywistym chronionym zasobem.
    func validate<Response: Decodable & Sendable>(
        _ endpoint: ProtectedEndpoint, as type: Response.Type,
        accepts: (Response) -> Bool
    ) async throws {
        guard let context = manager.validationContext() else { throw AuthenticationError.sessionExpired }
        manager.beginValidation(ifMatching: context.sessionID)
        do {
            let response = try await client.authorizedGET(endpoint, token: context.token, as: type)
            try Task.checkCancellation()
            guard accepts(response) else { throw NetworkError.invalidResponse }
            guard manager.sessionID == context.sessionID else { throw CancellationError() }
            manager.markServerValidated(ifMatching: context.sessionID)
            guard manager.state == .authenticated, manager.sessionID == context.sessionID else {
                throw AuthenticationError.sessionExpired
            }
        } catch NetworkError.httpStatus(401) {
            try Task.checkCancellation()
            guard manager.sessionID == context.sessionID else { throw CancellationError() }
            manager.invalidateSession(ifMatching: context.sessionID)
            throw AuthenticationError.sessionExpired
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            guard manager.sessionID == context.sessionID else { throw CancellationError() }
            manager.validationFailed(error.localizedDescription, ifMatching: context.sessionID)
            throw error
        }
    }
}
