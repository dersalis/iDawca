import Foundation
import Observation

/// Stan ekranu logowania. Sesja jest na razie przechowywana wyłącznie w pamięci.
@MainActor
@Observable
final class LoginViewModel {
    private(set) var state: AuthenticationState = .unauthenticated
    private(set) var session: UserSession?
    private(set) var errorMessage: String?
    private(set) var rememberSessionRequested = false

    @ObservationIgnored private let authenticationService: AuthenticationService

    init(authenticationService: AuthenticationService = AuthenticationService()) {
        self.authenticationService = authenticationService
    }

    var isLoading: Bool { state.isLoading }

    /// Blokuje kolejne próby jeszcze przed uruchomieniem zadania asynchronicznego.
    func login(username: String, password: String, rememberSession: Bool) {
        guard state == .unauthenticated || state == .sessionExpired else { return }
        errorMessage = nil
        session = nil
        rememberSessionRequested = false
        state = .authenticating

        // Hasło jest przechwytywane tylko na czas pojedynczej operacji.
        Task { [weak self, authenticationService] in
            do {
                let newSession = try await authenticationService.login(
                    username: username, password: password
                )
                try Task.checkCancellation()
                guard let self else { return }
                guard !newSession.isExpired() else {
                    self.state = .sessionExpired
                    self.errorMessage = AuthenticationError.sessionExpired.errorDescription
                    return
                }
                self.session = newSession
                self.rememberSessionRequested = rememberSession
                self.state = .authenticated
            } catch is CancellationError {
                self?.state = .unauthenticated
            } catch let error as AuthenticationError {
                self?.errorMessage = error.errorDescription
                self?.state = error == .sessionExpired ? .sessionExpired : .unauthenticated
            } catch {
                self?.errorMessage = AuthenticationError.unexpected.errorDescription
                self?.state = .unauthenticated
            }
        }
    }

    /// Lokalna kontrola daty ważności. Nie weryfikuje unieważnienia tokenu przez serwer.
    func expireSessionIfNeeded() {
        guard let session, session.isExpired() else { return }
        self.session = nil
        rememberSessionRequested = false
        errorMessage = AuthenticationError.sessionExpired.errorDescription
        state = .sessionExpired
    }
}
