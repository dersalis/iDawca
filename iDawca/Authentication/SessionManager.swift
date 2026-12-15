import Foundation
import Observation

/// Jedno źródło prawdy o sesji i stanie autoryzacji aplikacji.
/// Opcjonalnie zapisuje sesję w systemowym Keychain.
@MainActor
@Observable
final class SessionManager {
    private(set) var state: AuthenticationState = .checkingSession
    private(set) var session: UserSession?
    private(set) var errorMessage: String?
    private(set) var rememberSessionRequested = false
    private(set) var sessionID: UUID?
    // Przywrócony token wymaga potwierdzenia przez chroniony endpoint.
    private(set) var requiresServerValidation = false

    @ObservationIgnored private var activeAttempt: UUID?
    @ObservationIgnored private let keychain: any SessionStorage

    init() {
        self.keychain = GuardedSessionStorage(storage: KeychainService(), defaults: .standard)
    }

    #if DEBUG
    /// Izolowany magazyn testowy, bez dostępu do rzeczywistego Keychain.
    init(testStorage: any SessionStorage) {
        self.keychain = testStorage
    }
    #endif

    /// Przygotowanie do etapu przywracania sesji; nie odblokowuje Dashboardu.
    func loadRememberedSession() throws -> UserSession? {
        try keychain.load()
    }

    /// Jednorazowe przywrócenie sesji przy starcie aplikacji.
    /// Lokalna kontrola daty poprzedza potwierdzenie przez serwer.
    func restoreSessionIfNeeded(at date: Date = .now) {
        guard state == .checkingSession, session == nil else { return }
        do {
            guard let saved = try loadRememberedSession() else {
                state = .unauthenticated
                return
            }
            // Wygasła sesja nie może pozostać w Keychain ani trafić do walidacji HTTP.
            guard !saved.isExpired(at: date) else {
                invalidateSession()
                return
            }
            session = saved
            sessionID = UUID()
            rememberSessionRequested = true
            requiresServerValidation = true
            errorMessage = nil
            // Dostęp pozostaje zablokowany do potwierdzenia przez serwer.
            state = .checkingSession
        } catch {
            clearSession()
            errorMessage = AuthenticationError.secureStorageFailed.errorDescription
            state = .unauthenticated
        }
    }

    /// Wywołać dopiero po potwierdzeniu sesji przez chroniony endpoint.
    func markServerValidated(ifMatching id: UUID) {
        expireSessionIfNeeded()
        guard state == .checkingSession, sessionID == id else { return }
        requiresServerValidation = false
        errorMessage = nil
        state = .authenticated
    }

    /// Kontekst wyłącznie do sprawdzenia przywróconej sesji.
    func validationContext() -> SessionAuthorizationContext? {
        expireSessionIfNeeded()
        guard state == .checkingSession, requiresServerValidation,
              let session, let sessionID else { return nil }
        return SessionAuthorizationContext(token: session.token, sessionID: sessionID)
    }

    /// Czyści komunikat przed ponowną próbą weryfikacji.
    func beginValidation(ifMatching id: UUID) {
        guard state == .checkingSession, requiresServerValidation, sessionID == id else { return }
        errorMessage = nil
    }

    /// Błąd przejściowy nie usuwa zapamiętanej sesji ani nie odblokowuje danych.
    func validationFailed(_ message: String, ifMatching id: UUID) {
        guard state == .checkingSession, sessionID == id else { return }
        errorMessage = message
    }

    /// Rozpoczyna pojedynczą próbę logowania.
    func beginLogin() -> UUID? {
        guard state == .unauthenticated || state == .sessionExpired else { return nil }
        clearSession()
        // Przed nową autoryzacją usuwamy poprzedni zapis, również gdy
        // użytkownik zmienił konto lub wyłączył zapamiętywanie.
        do {
            try keychain.delete()
        } catch {
            errorMessage = AuthenticationError.secureStorageFailed.errorDescription
            return nil
        }
        errorMessage = nil
        let attempt = UUID()
        activeAttempt = attempt
        state = .authenticating
        return attempt
    }

    /// Ignoruje spóźnione odpowiedzi po wylogowaniu lub anulowaniu próby.
    func completeLogin(_ newSession: UserSession, rememberSession: Bool, attempt: UUID) {
        guard activeAttempt == attempt, state == .authenticating else { return }
        activeAttempt = nil
        guard !newSession.isExpired() else {
            invalidateSession()
            return
        }
        do {
            if rememberSession {
                try keychain.save(newSession)
            } else {
                try keychain.delete()
            }
        } catch {
            clearSession()
            state = .unauthenticated
            errorMessage = AuthenticationError.secureStorageFailed.errorDescription
            return
        }
        session = newSession
        sessionID = UUID()
        rememberSessionRequested = rememberSession
        errorMessage = nil
        state = .authenticated
    }

    func failLogin(_ error: AuthenticationError, attempt: UUID) {
        guard activeAttempt == attempt else { return }
        activeAttempt = nil
        clearSession()
        errorMessage = error.errorDescription
        state = error == .sessionExpired ? .sessionExpired : .unauthenticated
    }

    func cancelLogin(attempt: UUID) {
        guard activeAttempt == attempt else { return }
        logout()
    }

    /// Sprawdza lokalną datę ważności, bez komunikacji z serwerem.
    func expireSessionIfNeeded(at date: Date = .now) {
        guard let session, session.isExpired(at: date) else { return }
        invalidateSession()
    }

    /// Zwraca token i identyfikator sesji dla przyszłych usług API.
    /// Identyfikator pozwala odrzucić spóźniony błąd HTTP 401 starej sesji.
    func authorizationContext() throws -> SessionAuthorizationContext {
        expireSessionIfNeeded()
        guard state == .authenticated, !requiresServerValidation, let session, let sessionID else {
            throw AuthenticationError.sessionExpired
        }
        return SessionAuthorizationContext(token: session.token, sessionID: sessionID)
    }

    /// Wywoływać po potwierdzonym HTTP 401 dla chronionego zasobu, nie dla logowania.
    func invalidateSession(ifMatching id: UUID) {
        guard sessionID == id else { return }
        invalidateSession()
    }

    /// Wylogowanie lokalne; endpoint wylogowania portalu nie jest jeszcze znany.
    func logout() {
        activeAttempt = nil
        clearSession()
        state = .unauthenticated
        do {
            try keychain.delete()
            errorMessage = nil
        } catch {
            errorMessage = AuthenticationError.secureStorageFailed.errorDescription
        }
    }

    private func invalidateSession() {
        activeAttempt = nil
        clearSession()
        state = .sessionExpired
        do {
            try keychain.delete()
            errorMessage = AuthenticationError.sessionExpired.errorDescription
        } catch {
            errorMessage = AuthenticationError.secureStorageFailed.errorDescription
        }
    }

    private func clearSession() {
        session = nil
        sessionID = nil
        rememberSessionRequested = false
        requiresServerValidation = false
    }
}

/// Dane potrzebne do autoryzacji jednego żądania. Nie zapisywać ani nie logować.
nonisolated struct SessionAuthorizationContext: Sendable {
    let token: String
    let sessionID: UUID
}
