import Foundation
import Observation

/// Łączy formularz logowania z usługą autoryzacji i centralną sesją.
@MainActor
@Observable
final class LoginViewModel {
    let sessionManager: SessionManager
    @ObservationIgnored private let authenticationService: AuthenticationService
    @ObservationIgnored private var loginTask: Task<Void, Never>?

    init(authenticationService: AuthenticationService = AuthenticationService(),
         sessionManager: SessionManager? = nil) {
        self.authenticationService = authenticationService
        // Tworzenie sesji wewnątrz inicjalizatora izolowanego do MainActor.
        self.sessionManager = sessionManager ?? SessionManager()
    }

    // Zachowany interfejs używany przez istniejący ContentView.
    var state: AuthenticationState { sessionManager.state }
    var session: UserSession? { sessionManager.session }
    var errorMessage: String? { sessionManager.errorMessage }
    var rememberSessionRequested: Bool { sessionManager.rememberSessionRequested }
    var isLoading: Bool { state.isLoading }

    func login(username: String, password: String, rememberSession: Bool) {
        guard let attempt = sessionManager.beginLogin() else { return }
        loginTask = Task { [weak self, authenticationService, sessionManager] in
            defer {
                // Nie usuwamy uchwytu nowszego zadania po spóźnionej odpowiedzi.
                if let self, self.currentAttempt == attempt {
                    self.loginTask = nil
                    self.currentAttempt = nil
                }
            }
            do {
                let session = try await authenticationService.login(username: username, password: password)
                try Task.checkCancellation()
                guard self != nil else {
                    sessionManager.cancelLogin(attempt: attempt)
                    return
                }
                sessionManager.completeLogin(session, rememberSession: rememberSession, attempt: attempt)
            } catch is CancellationError {
                sessionManager.cancelLogin(attempt: attempt)
            } catch let error as AuthenticationError {
                sessionManager.failLogin(error, attempt: attempt)
            } catch {
                sessionManager.failLogin(.unexpected, attempt: attempt)
            }
        }
        currentAttempt = attempt
    }

    @ObservationIgnored private var currentAttempt: UUID?

    func restoreSessionIfNeeded() {
        sessionManager.restoreSessionIfNeeded()
    }

    func expireSessionIfNeeded() {
        sessionManager.expireSessionIfNeeded()
    }

    /// Anuluje trwające logowanie i usuwa sesję z pamięci.
    func logout() {
        loginTask?.cancel()
        loginTask = nil
        currentAttempt = nil
        sessionManager.logout()
    }
}
