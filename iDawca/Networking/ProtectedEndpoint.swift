import Foundation

/// Konfiguracja chronionego endpointu. Uzupełnić dopiero po analizie nagłówków portalu.
nonisolated struct ProtectedEndpoint: Sendable {
    enum Authorization: Sendable {
        case bearer
        case header(name: String, prefix: String)
    }

    let path: String
    let authorization: Authorization

    // Brak potwierdzonego adresu i nagłówka: domyślnie nie wysyłamy tokenu.
    static let sessionValidation: ProtectedEndpoint? = nil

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
