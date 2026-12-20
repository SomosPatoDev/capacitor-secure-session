import Foundation
import Security

enum KeychainError: Error {
    case unavailable(OSStatus)
}

/// Generic password items, readable after the first unlock and never synced, backed up or moved to another device.
final class KeychainStore {
    let service: String
    private let lock = NSLock()

    init(service: String) {
        self.service = service
    }

    func get(_ key: String) throws -> String? {
        lock.lock()
        defer { lock.unlock() }
        var query = baseQuery(key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.unavailable(status) }
        guard let data = result as? Data, let value = String(data: data, encoding: .utf8) else {
            SecItemDelete(baseQuery(key) as CFDictionary)
            return nil
        }
        return value
    }

    func set(_ key: String, _ value: String) throws {
        lock.lock()
        defer { lock.unlock() }
        let attributes: [String: Any] = [
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        var status = SecItemUpdate(baseQuery(key) as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(baseQuery(key).merging(attributes) { $1 } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeychainError.unavailable(status) }
    }

    func remove(_ key: String) throws {
        lock.lock()
        defer { lock.unlock() }
        try delete(baseQuery(key))
    }

    func removeAll() throws {
        lock.lock()
        defer { lock.unlock() }
        try delete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service])
    }

    private func delete(_ query: [String: Any]) throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError.unavailable(status) }
    }

    private func baseQuery(_ key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrSynchronizable as String: false
        ]
    }
}
