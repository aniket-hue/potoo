import Foundation

/// Who the token belongs to and what it may do. GitHub sends the last part in response headers.
struct Account {
    struct User: Decodable {
        let login: String
        let name: String?
        let avatar_url: URL?
    }

    let user: User
    /// Nil for fine-grained tokens, which do not report scopes.
    let scopes: [String]?
    let expires: Date?
    let remaining: Int?
    let limit: Int?

    func allows(_ scope: String) -> Bool {
        guard let scopes else { return true }
        if scopes.contains(scope) { return true }
        // A wider scope includes the read-only one.
        return scope == "read:org" && (scopes.contains("write:org") || scopes.contains("admin:org"))
    }
}
