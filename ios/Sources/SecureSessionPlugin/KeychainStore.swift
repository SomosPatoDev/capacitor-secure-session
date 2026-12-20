import Foundation
import Security

enum KeychainError: Error {
    case unavailable(OSStatus)
}

protocol KeychainAPI {
    func copyMatching(_ query: [String: Any]) -> (OSStatus, AnyObject?)
    func add(_ attributes: [String: Any]) -> OSStatus
    func update(_ query: [String: Any], _ attributes: [String: Any]) -> OSStatus
    func delete(_ query: [String: Any]) -> OSStatus
}

struct SystemKeychain: KeychainAPI {
    func copyMatching(_ query: [String: Any]) -> (OSStatus, AnyObject?) {
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return (status, result)
    }

    func add(_ attributes: [String: Any]) -> OSStatus {
        SecItemAdd(attributes as CFDictionary, nil)
    }

    func update(_ query: [String: Any], _ attributes: [String: Any]) -> OSStatus {
        SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
    }

    func delete(_ query: [String: Any]) -> OSStatus {
        SecItemDelete(query as CFDictionary)
    }
}

/// Generic password items, readable after the first unlock and never synced, backed up or moved to another device.
final class KeychainStore {
    let service: String
    private let keychain: KeychainAPI
    private let lock = NSLock()

    init(service: String, keychain: KeychainAPI = SystemKeychain()) {
        self.service = service
        self.keychain = keychain
    }

    func get(_ key: String) throws -> String? {
        lock.lock()
        defer { lock.unlock() }
        var query = itemQuery(key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        let (status, result) = keychain.copyMatching(query)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.unavailable(status) }
        guard let data = result as? Data, let value = String(data: data, encoding: .utf8) else {
            _ = keychain.delete(itemQuery(key))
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
        var status = keychain.update(itemQuery(key), attributes)
        if status == errSecItemNotFound {
            status = keychain.add(itemQuery(key).merging(attributes) { $1 })
        }
        guard status == errSecSuccess else { throw KeychainError.unavailable(status) }
    }

    func remove(_ key: String) throws {
        lock.lock()
        defer { lock.unlock() }
        try delete(itemQuery(key))
    }

    func removeAll() throws {
        lock.lock()
        defer { lock.unlock() }
        try delete(serviceQuery())
    }

    private func delete(_ query: [String: Any]) throws {
        let status = keychain.delete(query)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError.unavailable(status) }
    }

    private func serviceQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrSynchronizable as String: false
        ]
    }

    private func itemQuery(_ key: String) -> [String: Any] {
        serviceQuery().merging([kSecAttrAccount as String: key]) { $1 }
    }
}
