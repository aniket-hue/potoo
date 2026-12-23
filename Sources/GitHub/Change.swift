import Foundation

struct Change: Decodable, Equatable {
    let sha: String?
    let filename: String
    let status: String
    let previous_filename: String?
    let additions: Int
    let deletions: Int
    let patch: String?
}
