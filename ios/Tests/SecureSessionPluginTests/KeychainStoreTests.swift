import XCTest
@testable import SecureSessionPlugin

final class KeychainStoreTests: XCTestCase {
    private var store: KeychainStore!

    override func setUpWithError() throws {
        store = KeychainStore(service: "secure-session.tests.\(UUID().uuidString)")
    }

    override func tearDownWithError() throws {
        try store.removeAll()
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
    }

    func testRemove() throws {
        try store.set("session", "value")
        try store.remove("session")
        XCTAssertNil(try store.get("session"))
        try store.remove("session")
    }

    func testKeysAndServicesAreSeparate() throws {
        let other = KeychainStore(service: "secure-session.tests.\(UUID().uuidString)")
        defer { try? other.removeAll() }
        try store.set("a", "1")
        try store.set("b", "2")
        try other.set("a", "3")
        XCTAssertEqual(try store.get("a"), "1")
        XCTAssertEqual(try store.get("b"), "2")
        XCTAssertEqual(try other.get("a"), "3")
        try store.removeAll()
        XCTAssertNil(try store.get("a"))
        XCTAssertEqual(try other.get("a"), "3")
    }

    func testItemsStayOnThisDevice() throws {
        try store.set("session", "value")
        var result: AnyObject?
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: store.service,
            kSecAttrAccount as String: "session",
            kSecReturnAttributes as String: true
        ]
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess)
        let item = try XCTUnwrap(result as? [String: Any])
        XCTAssertEqual(item[kSecAttrAccessible as String] as? String, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
    }
}
