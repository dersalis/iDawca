import Foundation

/// Konfiguracja chronionych endpointów potwierdzonych w portalu.
nonisolated struct ProtectedEndpoint: Sendable {
    enum Authorization: Sendable {
        case bearer
        case header(name: String, prefix: String)
    }

    let path: String
    let authorization: Authorization

    // Potwierdzony adres i nagłówek Bearer.
    static let hello = ProtectedEndpoint(path: "/api/hello", authorization: .bearer)
    static let sessionValidation: ProtectedEndpoint? = hello

    var url: URL? {
        guard path.hasPrefix("/api/"), !path.contains("?"), !path.contains("#"),
              !path.contains("%"), !path.contains("\\"),
              !path.split(separator: "/").contains(".."),
              !path.split(separator: "/").contains(".") else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "edawca.rckik.poznan.pl"
        components.path = path
        return components.url
    }
}
