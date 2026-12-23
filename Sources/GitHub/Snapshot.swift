import Foundation

struct Snapshot: Decodable {
    struct Head: Decodable {
        struct Repo: Decodable {
            let full_name: String
            let default_branch: String?
        }

        let ref: String
        let sha: String
        let repo: Repo?
    }

    let head: Head
    let base: Head
    let changed_files: Int
    let commits: Int
    let user: Pull.Author?
    let requested_reviewers: [Pull.Author]?
    let requested_teams: [Team]?
    let body: String?
    let state: String
    let created_at: Date?
}
