import Foundation

struct Pull: Codable, Identifiable {
    struct Author: Codable { let login: String }
    let node_id: String
    var details: Details?
    var paths: [String]?
    let author: Author?
    let commentsCount: Int
    let isDraft: Bool?
    struct Merge: Codable { let merged_at: String? }
    let pull_request: Merge?
    let updatedAt: Date
    let state: String
    let number: Int
    let title: String
    let url: URL
    var repo: String { url.pathComponents.dropFirst().prefix(2).joined(separator: "/") }

    enum CodingKeys: String, CodingKey {
        case author = "user", commentsCount = "comments", isDraft = "draft", updatedAt = "updated_at"
        case url = "html_url", number, title, state, node_id, pull_request
    }

    var id: String { "\(repo)#\(number)" }
    var endpoint: String { "repos/\(repo)/pulls/\(number)" }
}
