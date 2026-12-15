import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Klient HTTP portalu. Nie zarządza sesją użytkownika ani interfejsem.
actor EDawcaClient {
    private let session: URLSession
    private let testTransport: (@Sendable (URLRequest) async throws -> (Data, URLResponse))?

    /// Własna sesja bez trwałych cookies, pamięci podręcznej i poświadczeń.
    init() {
        self.testTransport = nil
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        session = URLSession(
            configuration: configuration,
            delegate: EDawcaRedirectDelegate(),
            delegateQueue: nil
        )
    }

    #if DEBUG
    /// Transport zastępczy wyłącznie do testów; nie wykonuje żądań sieciowych.
    init(testTransport: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse)) {
        self.testTransport = testTransport
        session = URLSession(configuration: .ephemeral)
    }
    #endif

    /// Wysyła dane logowania; odpowiedź nie jest jeszcze zapisywana lokalnie.
    func login(_ credentials: LoginRequest) async throws -> LoginResponse {
        var request = makeRequest(for: .login)
        do {
            request.httpBody = try JSONEncoder().encode(credentials)
        } catch {
            throw NetworkError.encodingFailed
        }
        return try await perform(request, as: LoginResponse.self, isLogin: true)
    }

    /// Pobiera JSON z potwierdzonego chronionego endpointu, bez przekierowań.
    func authorizedGET<Response: Decodable & Sendable>(
        _ endpoint: ProtectedEndpoint, token: String, as type: Response.Type
    ) async throws -> Response {
        guard let url = endpoint.url, !token.isEmpty,
              !token.contains("\r"), !token.contains("\n") else {
            throw NetworkError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        switch endpoint.authorization {
        case .bearer:
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        case let .header(name, prefix):
            guard !name.isEmpty, name.utf8.allSatisfy({ byte in
                (65...90).contains(byte) || (97...122).contains(byte) ||
                (48...57).contains(byte) || byte == 45
            }), !prefix.contains("\r"), !prefix.contains("\n") else {
                throw NetworkError.invalidResponse
            }
            request.setValue(prefix + token, forHTTPHeaderField: name)
        }
        return try await perform(request, as: type)
    }

    private func makeRequest(for endpoint: EDawcaEndpoint) -> URLRequest {
        var request = URLRequest(url: endpoint.url)
        request.httpMethod = endpoint.method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("pl-PL", forHTTPHeaderField: "Accept-Language")
        return request
    }

    /// Wspólna obsługa transportu, kodów HTTP i dekodowania JSON.
    private func perform<Response: Decodable & Sendable>(
        _ request: URLRequest,
        as type: Response.Type,
        isLogin: Bool = false
    ) async throws -> Response {
        let data: Data
        let response: URLResponse
        do {
            if let testTransport {
                (data, response) = try await testTransport(request)
            } else {
                (data, response) = try await session.data(for: request)
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError {
            if Task.isCancelled || error.code == .cancelled {
                throw CancellationError()
            }
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost,
                 .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                throw NetworkError.noConnection
            case .timedOut:
                throw NetworkError.timeout
            case .secureConnectionFailed, .serverCertificateHasBadDate,
                 .serverCertificateUntrusted, .serverCertificateHasUnknownRoot,
                 .serverCertificateNotYetValid, .clientCertificateRejected,
                 .clientCertificateRequired, .appTransportSecurityRequiresSecureConnection:
                throw NetworkError.secureConnectionFailed
            default:
                throw NetworkError.transportFailure
            }
        } catch {
            throw NetworkError.transportFailure
        }
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        guard !(300...399).contains(http.statusCode) else {
            throw NetworkError.redirectRejected
        }
        guard (200...299).contains(http.statusCode) else {
            // Portal zwraca HTTP 500 dla błędnego hasła. Rozpoznajemy
            // wyłącznie potwierdzony komunikat, tylko dla operacji logowania.
            if isLogin, http.statusCode == 500,
               let mime = http.mimeType?.lowercased(),
               mime == "application/json" || mime.hasSuffix("+json"),
               let error = try? JSONDecoder().decode(APIErrorResponse.self, from: data),
               error.message == "Bad credentials" {
                throw NetworkError.loginBadCredentials
            }
            throw NetworkError.httpStatus(http.statusCode)
        }
        guard let mime = http.mimeType?.lowercased(),
              mime == "application/json" || mime.hasSuffix("+json") else {
            throw NetworkError.invalidContentType
        }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw NetworkError.decodingFailed
        }
    }

    deinit {
        session.invalidateAndCancel()
    }
}

/// Blokuje przekierowania, aby dane logowania nie trafiły pod inny adres.
private final class EDawcaRedirectDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
