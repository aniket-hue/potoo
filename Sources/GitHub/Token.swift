import Foundation
import Security

/// The personal access token the user pastes in Settings, kept in the login Keychain.
enum Token {
    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.review.mac.github",
    ]

    // Kept in memory after the first read. Keychain is slow, and may ask for permission on every read.
    private static let lock = NSLock()
    private static var cached: String?

    /// Checks without reading the secret, so macOS never asks for permission.
    static var exists: Bool { SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess }

    static func read() -> String? {
        lock.withLock {
            if cached == nil { cached = load() }
            return cached
        }
    }

    private static func load() -> String? {
        var item: CFTypeRef?
        var search = query
        search[kSecReturnData as String] = true
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String?) throws {
        lock.withLock { cached = nil }
        SecItemDelete(query as CFDictionary)
        guard let token else { return }
        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw ReviewError("Keychain refused the token (error \(status)).") }
    }
}
