import Foundation

/// Interfejs magazynu sesji używany wyłącznie z głównego aktora.
@MainActor
protocol SessionStorage {
    func save(_ session: UserSession) throws
    func load() throws -> UserSession?
    func delete() throws
}

extension KeychainService: SessionStorage {}
