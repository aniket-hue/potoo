import Foundation

private struct Graph<T: Decodable>: Decodable {
    struct Failure: Decodable { let message: String }
    let data: T?
    let errors: [Failure]?
}

extension GitHub {
    static func graph<T: Decodable>(_ query: String, _ variables: [String: Any]) async throws -> T {
        let data = try JSONSerialization.data(withJSONObject: ["query": query, "variables": variables])
        let result: Graph<T> = try await run("graphql", method: "POST", body: data)
        // GraphQL reports errors with status 200, so check the body.
        if let error = result.errors?.first { throw ReviewError(error.message) }
        guard let value = result.data else { throw ReviewError("GitHub returned no data.") }
        return value
    }
}
