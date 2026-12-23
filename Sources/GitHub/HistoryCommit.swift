import Foundation

struct HistoryCommit: Decodable, Identifiable {
    struct Person: Decodable {
        let name: String?
        let date: Date?
    }

    struct Body: Decodable {
        let message: String
        let author: Person?
    }

    let commit: Body
    let author: Pull.Author?
    let sha: String
    let html_url: URL
    var id: String { sha }
}
