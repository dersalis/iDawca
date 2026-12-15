import Foundation

/// Wyłącznie potwierdzone endpointy portalu eDawca.
nonisolated enum EDawcaEndpoint: Sendable {
    case login

    var url: URL {
        switch self {
        case .login:
            URL(string: "https://edawca.rckik.poznan.pl/api/auth/login")!
        }
    }

    var method: String {
        switch self {
        case .login: "POST"
        }
    }
}
