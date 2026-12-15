import Foundation

/// Interfejs magazynu sesji używany wyłącznie z głównego aktora.
@MainActor
protocol SessionStorage {
    func save(_ session: UserSession) throws
    func load() throws -> UserSession?
    func delete() throws
}

extension KeychainService: SessionStorage {}

/// Blokuje przywracanie sesji, której usunięcie z Keychain mogło się nie udać.
/// W preferencjach zapisuje wyłącznie flagę, nigdy token ani dane użytkownika.
@MainActor
final class GuardedSessionStorage: SessionStorage {
    private let storage: any SessionStorage
    private let defaults: UserDefaults
    private let key = "iDawca.auth.sessionRestoreBlocked.v1"

    init(storage: any SessionStorage, defaults: UserDefaults) {
        self.storage = storage
        self.defaults = defaults
    }

    func save(_ session: UserSession) throws {
        // Nie odblokowujemy przywracania przed udanym zapisem nowej sesji.
        defaults.set(true, forKey: key)
        try storage.save(session)
        defaults.set(false, forKey: key)
    }

    func load() throws -> UserSession? {
        if defaults.bool(forKey: key) {
            // Ponawiamy czyszczenie, ale nie odczytujemy starego tokenu.
            try storage.delete()
            return nil
        }
        return try storage.load()
    }

    func delete() throws {
        // Flaga pozostaje ustawiona także przy błędzie Keychain.
        defaults.set(true, forKey: key)
        try storage.delete()
    }
}
