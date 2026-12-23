import Foundation

/// Logs redirect to another host's storage, which must never see the token.
private final class Redirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        var next = request
        if next.url?.host() != "api.github.com" { next.setValue(nil, forHTTPHeaderField: "Authorization") }
        completionHandler(next)
    }
}

enum GitHub {
    private static let redirects = Redirects()

    private static let api = URL(string: "https://api.github.com/")!

    static func send(_ url: URL, method: String = "GET", body: Data? = nil, limit: Int? = nil) async throws -> (
        Data, HTTPURLResponse
    ) {
        try Task.checkCancellation()
        guard let token = Token.read() else { throw ReviewError("Add a GitHub token in Settings (⌘,), then refresh.") }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        var data = Data()
        let response: URLResponse
        if let limit {
            // Stream so a huge blob stops at the limit instead of downloading whole.
            let (bytes, head) = try await URLSession.shared.bytes(for: request, delegate: redirects)
            for try await byte in bytes {
                data.append(byte)
                if data.count > limit { throw ReviewError("File too large to preview.") }
            }

            response = head
        } else {
            (data, response) = try await URLSession.shared.data(for: request, delegate: redirects)
        }

        guard let http = response as? HTTPURLResponse else { throw ReviewError("GitHub sent no HTTP response.") }
        guard (200..<300).contains(http.statusCode) else {
            struct Failure: Decodable { let message: String }
            let message =
                (try? JSONDecoder().decode(Failure.self, from: data))?.message
                ?? String(decoding: data.prefix(800), as: UTF8.self)
            if http.statusCode == 401 {
                throw ReviewError("GitHub rejected the token. Paste a new one in Settings (⌘,).")
            }

            throw ReviewError("GitHub \(http.statusCode): \(message)")
        }

        return (data, http)
    }

    static func decode<T: Decodable>(_ data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    /// `path` is relative to api.github.com and may carry its own query string.
    static func run<T: Decodable>(_ path: String, method: String = "GET", body: Data? = nil, limit: Int? = nil)
        async throws -> T
    {
        guard let url = URL(string: path, relativeTo: api) else { throw ReviewError("Invalid GitHub path \(path).") }
        return try decode(try await send(url, method: method, body: body, limit: limit).0)
    }

    static func submit<T: Decodable>(_ endpoint: String, _ payload: [String: Any], method: String = "POST") async throws
        -> T
    {
        let data = try JSONSerialization.data(withJSONObject: payload)
        return try await run(endpoint, method: method, body: data)
    }

    static func pages<T: Decodable>(_ endpoint: String) async throws -> [T] {
        var next = URL(string: endpoint + "?per_page=100", relativeTo: api)
        var items: [T] = []
        while let url = next {
            let (data, response) = try await send(url)
            items += try decode(data) as [T]
            next = nextPage(response)
        }

        return items
    }

    /// GitHub lists the next page as <url>; rel="next" in the Link header.
    private static func nextPage(_ response: HTTPURLResponse) -> URL? {
        let links = (response.value(forHTTPHeaderField: "Link") ?? "").split(separator: ",")
        guard let link = links.first(where: { $0.contains("rel=\"next\"") }),
            let address = link.split(separator: ";").first
        else { return nil }
        return URL(string: address.trimmingCharacters(in: CharacterSet(charactersIn: " <>")))
    }
}
