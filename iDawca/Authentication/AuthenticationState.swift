import Foundation

/// Stan autoryzacji wykorzystywany przez warstwę prezentacji.
/// Token pozostaje w warstwie zarządzania sesją, poza stanem UI.
enum AuthenticationState: Equatable, Sendable {
    case checkingSession
    case unauthenticated
    case authenticating
    case authenticated
    case sessionExpired
    case locked

    var allowsDashboardAccess: Bool { self == .authenticated }
    var isLoading: Bool {
        self == .checkingSession || self == .authenticating
    }
}
