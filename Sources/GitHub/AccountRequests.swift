import Foundation

extension GitHub {
    static func account() async throws -> Account {
        let (data, response) = try await send(URL(string: "https://api.github.com/user")!)
        func header(_ name: String) -> String? { response.value(forHTTPHeaderField: name) }
        let scopes = header("X-OAuth-Scopes")?.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        // Looks like "2027-03-01 09:30:00 UTC". The day is all Settings shows.
        let day = header("GitHub-Authentication-Token-Expiration").map { String($0.prefix(10)) }
        return Account(
            user: try decode(data),
            scopes: scopes,
            expires: day.flatMap { try? Date($0, strategy: .iso8601.year().month().day()) },
            remaining: header("X-RateLimit-Remaining").flatMap(Int.init),
            limit: header("X-RateLimit-Limit").flatMap(Int.init)
        )
    }
}
