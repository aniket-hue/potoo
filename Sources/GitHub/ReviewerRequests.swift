import Foundation

extension GitHub {
    static func request(_ pr: Pull, members: Set<String>) async -> String {
        var sending = false
        do {
            let owner = pr.repo.split(separator: "/")[0].lowercased()
            let people = members.filter { !$0.contains("/") }
            let teams = members.subtracting(people)
            guard teams.allSatisfy({ $0.hasPrefix(owner + "/") }) else {
                return "Skipped · team belongs to another organization"
            }

            if !teams.isEmpty {
                let available: [Team] = try await pages("repos/\(pr.repo)/teams")
                guard teams.isSubset(of: available.map({ owner + "/" + $0.slug.lowercased() })) else {
                    return "Skipped · could not verify team access"
                }
            }

            let live = try await snapshot(pr)
            guard live.state == "open", let author = live.user, let reviewers = live.requested_reviewers,
                let existingTeams = live.requested_teams
            else { return "Skipped · closed or missing reviewer data" }
            if let expected = pr.details?.headRefOid, expected != live.head.sha { return "Skipped · PR changed" }
            let users = people.subtracting(reviewers.map { $0.login.lowercased() }).subtracting([
                author.login.lowercased()
            ])
            let slugs = teams.subtracting(existingTeams.map { owner + "/" + $0.slug.lowercased() })
                .map { String($0.dropFirst(owner.count + 1)) }
            if users.isEmpty && slugs.isEmpty { return "Skipped · already requested or author" }
            sending = true
            struct Confirmation: Decodable { let number: Int }
            let response: Confirmation = try await submit(
                pr.endpoint + "/requested_reviewers",
                ["reviewers": users.sorted(), "team_reviewers": slugs]
            )
            guard response.number == pr.number else { return "Unconfirmed · check GitHub before retrying" }
            return "Sent · " + (users.sorted() + slugs).joined(separator: ", ")
        } catch {
            if sending { return "Unconfirmed · check GitHub before retrying · \(error.localizedDescription)" }
            return "Skipped · \(error.localizedDescription)"
        }
    }
}
