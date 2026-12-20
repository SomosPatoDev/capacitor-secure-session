import XCTest
@testable import SecureSessionPlugin

final class FakeKeychain: KeychainAPI {
    struct Item {
        var data: Data
        var accessible: String
    }

    var items: [String: [String: Item]] = [:]
    var failure: OSStatus?
    var queries: [[String: Any]] = []

    func copyMatching(_ query: [String: Any]) -> (OSStatus, AnyObject?) {
        queries.append(query)
        if let failure { return (failure, nil) }
        guard let item = items[service(query)]?[query[kSecAttrAccount as String] as? String ?? ""] else {
            return (errSecItemNotFound, nil)
        }
        return (errSecSuccess, item.data as NSData)
    }

    func add(_ attributes: [String: Any]) -> OSStatus {
        queries.append(attributes)
        if let failure { return failure }
        let account = attributes[kSecAttrAccount as String] as? String ?? ""
        guard items[service(attributes)]?[account] == nil else { return errSecDuplicateItem }
        items[service(attributes), default: [:]][account] = Item(
            data: attributes[kSecValueData as String] as? Data ?? Data(),
            accessible: attributes[kSecAttrAccessible as String] as? String ?? "")
        return errSecSuccess
    }

    func update(_ query: [String: Any], _ attributes: [String: Any]) -> OSStatus {
        queries.append(query)
        if let failure { return failure }
        let account = query[kSecAttrAccount as String] as? String ?? ""
        guard items[service(query)]?[account] != nil else { return errSecItemNotFound }
        items[service(query)]?[account] = Item(
            data: attributes[kSecValueData as String] as? Data ?? Data(),
            accessible: attributes[kSecAttrAccessible as String] as? String ?? "")
        return errSecSuccess
    }

    func delete(_ query: [String: Any]) -> OSStatus {
        queries.append(query)
        if let failure { return failure }
        let service = service(query)
        if let account = query[kSecAttrAccount as String] as? String {
            return items[service]?.removeValue(forKey: account) == nil ? errSecItemNotFound : errSecSuccess
        }
        return items.removeValue(forKey: service) == nil ? errSecItemNotFound : errSecSuccess
    }

    private func service(_ query: [String: Any]) -> String {
        query[kSecAttrService as String] as? String ?? ""
    }
}

final class KeychainStoreTests: XCTestCase {
    private var keychain: FakeKeychain!
    private var store: KeychainStore!

    override func setUp() {
        keychain = FakeKeychain()
        store = KeychainStore(service: "app.secure-session", keychain: keychain)
    }

    func testRoundTrips() throws {
        try store.set("session", "{\"access_token\":\"çã\"}")
        XCTAssertEqual(try store.get("session"), "{\"access_token\":\"çã\"}")
    }

    func testMissingKeyIsNil() throws {
        XCTAssertNil(try store.get("missing"))
    }

    func testOverwrites() throws {
        try store.set("session", "old")
        try store.set("session", "new")
        XCTAssertEqual(try store.get("session"), "new")
        XCTAssertEqual(keychain.items["app.secure-session"]?.count, 1)
    }

    func testRemove() throws {
        try store.set("session", "value")
        try store.remove("session")
        XCTAssertNil(try store.get("session"))
        try store.remove("session")
    }

    func testRemoveAllOnlyTouchesItsService() throws {
        let other = KeychainStore(service: "other", keychain: keychain)
        try store.set("a", "1")
        try store.set("b", "2")
        try other.set("a", "3")
        try store.removeAll()
        XCTAssertNil(try store.get("a"))
        XCTAssertNil(try store.get("b"))
        XCTAssertEqual(try other.get("a"), "3")
    }

    func testItemsStayOnThisDevice() throws {
        try store.set("session", "value")
        try store.set("session", "again")
        let item = try XCTUnwrap(keychain.items["app.secure-session"]?["session"])
        XCTAssertEqual(item.accessible, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
        for query in keychain.queries {
            XCTAssertEqual(query[kSecAttrSynchronizable as String] as? Bool, false)
            XCTAssertEqual(query[kSecClass as String] as? String, kSecClassGenericPassword as String)
        }
    }

    func testKeychainErrorsThrow() {
        keychain.failure = -34018
        XCTAssertThrowsError(try store.get("session"))
        XCTAssertThrowsError(try store.set("session", "value"))
        XCTAssertThrowsError(try store.remove("session"))
        XCTAssertThrowsError(try store.removeAll())
    }

    func testUnreadableValueIsDropped() throws {
        keychain.items["app.secure-session"] = ["session": .init(data: Data([0xFF, 0xFE]), accessible: "")]
        XCTAssertNil(try store.get("session"))
        XCTAssertNil(keychain.items["app.secure-session"]?["session"])
    }
}
