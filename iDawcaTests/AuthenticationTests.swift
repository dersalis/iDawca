import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import iDawca

/// Dane fikcyjne; testy nie korzystają z portalu ani prawdziwego Keychain.
@MainActor
private final class MemorySessionStorage: SessionStorage {
    var saved: UserSession?
    var failSave = false
    var failDelete = false
    var loadCount = 0
    func save(_ session: UserSession) throws {
        if failSave { throw AuthenticationError.secureStorageFailed }
        saved = session
    }
    func load() throws -> UserSession? { loadCount += 1; return saved }
    func delete() throws {
        if failDelete { throw AuthenticationError.secureStorageFailed }
        saved = nil
    }
}

nonisolated private struct TestPayload: Codable, Sendable {
    let ok: Bool
}

@Suite("Autoryzacja iDawca")
@MainActor
struct AuthenticationTests {
    private func session() throws -> UserSession {
        try UserSession(response: LoginResponse(username: "test", token: "fake-token", roles: ["ROLE_USER"], expired: Int64(Date().addingTimeInterval(3600).timeIntervalSince1970 * 1000)))
    }

    private func loggedIn(_ storage: MemorySessionStorage, remember: Bool = true) throws -> SessionManager {
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        let attempt = try #require(manager.beginLogin())
        manager.completeLogin(try session(), rememberSession: remember, attempt: attempt)
        #expect(manager.state == .authenticated)
        return manager
    }

    @Test func loginRequestAndResponse() async throws {
        let client = EDawcaClient(testTransport: { request in
            #expect(request.url?.absoluteString == "https://edawca.rckik.poznan.pl/api/auth/login")
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
            let body = try #require(request.httpBody)
            let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: String])
            #expect(json == ["username": "test", "password": "fake-password"])
            let expiration = Int64(Date().addingTimeInterval(3600).timeIntervalSince1970 * 1000)
            let data = Data("""
            {"username":"test","token":"fake-token","roles":["ROLE_USER"],"expired":\(expiration)}
            """.utf8)
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type":"application/json"]))
            return (data, response)
        })
        let result = try await AuthenticationService(client: client).login(username: " test ", password: "fake-password")
        #expect(result.token == "fake-token")
        #expect(!result.isExpired())
    }

    @Test func invalidCredentials() async throws {
        let client = EDawcaClient(testTransport: { request in
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil))
            return (Data(), response)
        })
        await #expect(throws: AuthenticationError.invalidCredentials) {
            try await AuthenticationService(client: client).login(username: "test", password: "wrong")
        }
    }

    @Test(arguments: [
        #"{"status":"INTERNAL_SERVER_ERROR","message":"Bad credentials","errors":["error occurred"]}"#,
        #"{"status":"INTERNAL_SERVER_ERROR","message":"Database unavailable"}"#,
        "not-json",
        ""
    ])
    func loginHTTP500(body: String) async throws {
        let client = EDawcaClient(testTransport: { request in
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: ["Content-Type": "application/json"]))
            return (Data(body.utf8), response)
        })
        let expected: AuthenticationError = body.contains("Bad credentials") ? .invalidCredentials : .serverUnavailable
        await #expect(throws: expected) {
            try await AuthenticationService(client: client).login(username: "test", password: "wrong")
        }
    }

    @Test func protectedHTTP500DoesNotBecomeLoginError() async throws {
        let storage = MemorySessionStorage()
        let manager = try loggedIn(storage)
        let client = EDawcaClient(testTransport: { request in
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: ["Content-Type": "application/json"]))
            return (Data(#"{"message":"Bad credentials"}"#.utf8), response)
        })
        let authorized = AuthorizedClient(manager: manager, client: client)
        await #expect(throws: NetworkError.httpStatus(500)) {
            try await authorized.get(.hello, as: TestPayload.self)
        }
        #expect(manager.state == .authenticated)
        #expect(storage.saved != nil)
    }

    @Test func expiryBoundary() throws {
        let value = try session()
        #expect(!value.isExpired(at: value.expirationDate.addingTimeInterval(-1)))
        #expect(value.isExpired(at: value.expirationDate))
        #expect(value.remainingTime(at: value.expirationDate) == 0)
    }

    @Test func rememberAndRestore() throws {
        let storage = MemorySessionStorage()
        _ = try loggedIn(storage)
        #expect(storage.saved != nil)
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        #expect(manager.state == .checkingSession)
        #expect(manager.requiresServerValidation)
        #expect(throws: AuthenticationError.sessionExpired) { try manager.authorizationContext() }
        let id = try #require(manager.validationContext()?.sessionID)
        manager.markServerValidated(ifMatching: id)
        #expect(manager.state == .authenticated)
    }

    @Test func noRemember() throws {
        let storage = MemorySessionStorage()
        _ = try loggedIn(storage, remember: false)
        #expect(storage.saved == nil)
    }

    @Test func expiryClearsStorage() throws {
        let storage = MemorySessionStorage()
        let manager = try loggedIn(storage)
        let value = try #require(manager.session)
        manager.expireSessionIfNeeded(at: value.expirationDate)
        #expect(manager.state == .sessionExpired)
        #expect(manager.session == nil)
        #expect(storage.saved == nil)
    }

    @Test func expiredRememberedSessionIsDeleted() throws {
        let storage = MemorySessionStorage()
        let previous = try loggedIn(storage)
        let value = try #require(previous.session)
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded(at: value.expirationDate)
        #expect(manager.state == .sessionExpired)
        #expect(manager.session == nil)
        #expect(storage.saved == nil)
        #expect(!manager.requiresServerValidation)
        #expect(manager.validationContext() == nil)
    }

    @Test func expiryWhileAwaitingValidation() throws {
        let storage = MemorySessionStorage()
        let previous = try loggedIn(storage)
        let value = try #require(previous.session)
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        let id = try #require(manager.validationContext()?.sessionID)
        manager.expireSessionIfNeeded(at: value.expirationDate)
        manager.markServerValidated(ifMatching: id)
        #expect(manager.state == .sessionExpired)
        #expect(manager.session == nil)
        #expect(storage.saved == nil)
    }

    @Test func lateLoginAfterLogout() throws {
        let storage = MemorySessionStorage()
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        let attempt = try #require(manager.beginLogin())
        #expect(manager.beginLogin() == nil)
        manager.logout()
        manager.completeLogin(try session(), rememberSession: true, attempt: attempt)
        #expect(manager.state == .unauthenticated)
        #expect(storage.saved == nil)
    }

    @Test func secureStorageFailure() throws {
        let storage = MemorySessionStorage()
        storage.failSave = true
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        let attempt = try #require(manager.beginLogin())
        manager.completeLogin(try session(), rememberSession: true, attempt: attempt)
        #expect(manager.state == .unauthenticated)
        #expect(manager.session == nil)
        #expect(manager.errorMessage != nil)
    }

    @Test(arguments: [401, 403, 429, 503])
    func protectedHTTPStatus(status: Int) async throws {
        let storage = MemorySessionStorage()
        let manager = try loggedIn(storage)
        let client = EDawcaClient(testTransport: { request in
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fake-token")
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil))
            return (Data(), response)
        })
        // Adres fikcyjny, przechwytywany przez transport testowy.
        let endpoint = ProtectedEndpoint(path: "/api/test-only", authorization: .bearer)
        let authorized = AuthorizedClient(manager: manager, client: client)
        if status == 401 {
            await #expect(throws: AuthenticationError.sessionExpired) { try await authorized.get(endpoint, as: TestPayload.self) }
            #expect(manager.state == .sessionExpired)
            #expect(storage.saved == nil)
        } else {
            await #expect(throws: NetworkError.httpStatus(status)) { try await authorized.get(endpoint, as: TestPayload.self) }
            #expect(manager.state == .authenticated)
            #expect(storage.saved != nil)
        }
    }

    @Test(arguments: [200, 401, 503])
    func validateRememberedSession(status: Int) async throws {
        let storage = MemorySessionStorage()
        _ = try loggedIn(storage)
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        let client = EDawcaClient(testTransport: { request in
            #expect(request.url?.path == "/api/hello")
            #expect(request.httpMethod == "GET")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fake-token")
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: ["Content-Type": "application/json"]))
            return (Data(#"{"donatedVolumeBlood":1.25,"firstNameVocative":"Test","text":"Test"}"#.utf8), response)
        })
        let authorized = AuthorizedClient(manager: manager, client: client)
        if status == 200 {
            try await authorized.validate(.hello, as: HelloResponse.self) { _ in true }
            #expect(manager.state == .authenticated)
        } else if status == 401 {
            await #expect(throws: AuthenticationError.sessionExpired) {
                try await authorized.validate(.hello, as: HelloResponse.self) { _ in true }
            }
            #expect(manager.state == .sessionExpired)
            #expect(storage.saved == nil)
        } else {
            await #expect(throws: NetworkError.httpStatus(status)) {
                try await authorized.validate(.hello, as: HelloResponse.self) { _ in true }
            }
            #expect(manager.state == .checkingSession)
            #expect(storage.saved != nil)
        }
    }

    @Test func retryClearsValidationError() throws {
        let storage = MemorySessionStorage()
        _ = try loggedIn(storage)
        let manager = SessionManager(testStorage: storage)
        manager.restoreSessionIfNeeded()
        let id = try #require(manager.validationContext()?.sessionID)
        manager.validationFailed("Błąd testowy", ifMatching: id)
        #expect(manager.errorMessage != nil)
        manager.beginValidation(ifMatching: id)
        #expect(manager.errorMessage == nil)
        #expect(manager.state == .checkingSession)
    }

    @Test func staleUnauthorizedDoesNotInvalidateNewSession() async throws {
        let storage = MemorySessionStorage()
        let manager = try loggedIn(storage)
        let oldID = manager.sessionID
        let client = EDawcaClient(testTransport: { request in
            await MainActor.run {
                manager.logout()
                if let attempt = manager.beginLogin(),
                   let newSession = try? UserSession(response: LoginResponse(
                    username: "new", token: "new-token", roles: ["ROLE_USER"],
                    expired: Int64(Date().addingTimeInterval(3600).timeIntervalSince1970 * 1000))) {
                    manager.completeLogin(newSession, rememberSession: true, attempt: attempt)
                }
            }
            let response = try #require(HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil))
            return (Data(), response)
        })
        let authorized = AuthorizedClient(manager: manager, client: client)
        await #expect(throws: CancellationError.self) {
            try await authorized.get(.hello, as: HelloResponse.self)
        }
        #expect(manager.state == .authenticated)
        #expect(manager.sessionID != oldID)
        #expect(manager.session?.token == "new-token")
        #expect(storage.saved?.token == "new-token")
    }

    @Test func confirmedEndpointConfiguration() {
        #expect(ProtectedEndpoint.sessionValidation?.url?.absoluteString == "https://edawca.rckik.poznan.pl/api/hello")
        #expect(ProtectedEndpoint(path: "/api/../login", authorization: .bearer).url == nil)
    }
    @Test func failedLogoutCannotRestoreOldToken() throws {
        let suite = "iDawcaTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let raw = MemorySessionStorage()
        let guarded = GuardedSessionStorage(storage: raw, defaults: defaults)
        let manager = SessionManager(testStorage: guarded)
        manager.restoreSessionIfNeeded()
        let attempt = try #require(manager.beginLogin())
        manager.completeLogin(try session(), rememberSession: true, attempt: attempt)
        #expect(manager.state == .authenticated)
        raw.failDelete = true
        manager.logout()
        #expect(manager.state == .unauthenticated)
        #expect(manager.session == nil)
        #expect(raw.saved != nil)
        let count = raw.loadCount
        let reopened = try #require(UserDefaults(suiteName: suite))
        let restarted = SessionManager(testStorage: GuardedSessionStorage(storage: raw, defaults: reopened))
        restarted.restoreSessionIfNeeded()
        #expect(restarted.state == .unauthenticated)
        #expect(restarted.session == nil)
        #expect(raw.loadCount == count)
        raw.failDelete = false
        let clean = SessionManager(testStorage: GuardedSessionStorage(storage: raw, defaults: reopened))
        clean.restoreSessionIfNeeded()
        #expect(clean.state == .unauthenticated)
        #expect(raw.saved == nil)
        let next = try #require(clean.beginLogin())
        clean.completeLogin(try session(), rememberSession: true, attempt: next)
        let restored = SessionManager(testStorage: GuardedSessionStorage(storage: raw, defaults: reopened))
        restored.restoreSessionIfNeeded()
        #expect(restored.requiresServerValidation)
    }

    @Test func failedSaveDoesNotUnlockRestoration() throws {
        let suite = "iDawcaTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let raw = MemorySessionStorage()
        let guarded = GuardedSessionStorage(storage: raw, defaults: defaults)
        try guarded.save(session())
        raw.failSave = true
        #expect(throws: AuthenticationError.secureStorageFailed) { try guarded.save(session()) }
        let count = raw.loadCount
        #expect(try guarded.load() == nil)
        #expect(raw.loadCount == count)
        #expect(raw.saved == nil)
    }
}
