import Foundation
import Security

/// Przechowuje wyłącznie sesję, nigdy hasło. Dostęp tylko na tym urządzeniu.
nonisolated struct KeychainService {
    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: (Bundle.main.bundleIdentifier ?? "iDawca") + ".edawca.session",
         kSecAttrAccount as String: "active-session",
         kSecAttrSynchronizable as String: false]
    }

    func save(_ session: UserSession) throws {
        guard !session.isExpired() else { throw AuthenticationError.sessionExpired }
        let data = try JSONEncoder().encode(session)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            for (key, value) in attributes { item[key] = value }
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else {
                throw AuthenticationError.secureStorageFailed
            }
        } else if status != errSecSuccess {
            throw AuthenticationError.secureStorageFailed
        }
    }

    /// Odczyt lokalny nie potwierdza ważności sesji na serwerze.
    func load() throws -> UserSession? {
        var item = query
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(item as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw AuthenticationError.secureStorageFailed
        }
        guard let session = try? JSONDecoder().decode(UserSession.self, from: data),
              !session.token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !session.username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !session.isExpired() else {
            try delete()
            return nil
        }
        return session
    }

    func delete() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AuthenticationError.secureStorageFailed
        }
    }
}
