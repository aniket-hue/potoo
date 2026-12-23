import Foundation

/// A PR in a stack: each one is built on the branch of the one before.
struct StackedPull: Decodable, Identifiable {
    let number: Int
    let title: String
    let headRefName: String
    let baseRefName: String
    let isCrossRepository: Bool
    var depth = 0
    var id: Int { number }
    // GitHub does not send the depth.
    private enum CodingKeys: String, CodingKey { case number, title, headRefName, baseRefName, isCrossRepository }
}

enum Stack {
    /// Puts each PR right after the one it is built on, and says how deep it sits. The rest keeps its order.
    static func arrange(_ pulls: [Pull]) -> (pulls: [Pull], parents: [String: Pull], depths: [String: Int]) {
        var heads: [String: Pull] = [:]
        for pr in pulls {
            // A fork's branch can share a name with one here, so it is never a base.
            guard pr.state == "open", let detail = pr.details, detail.isCrossRepository == false,
                let head = detail.headRefName
            else { continue }
            heads[pr.repo + "\n" + head] = pr
        }

        var parents: [String: Pull] = [:]
        var children: [String: [Pull]] = [:]
        for pr in pulls {
            guard let base = pr.details?.baseRefName, let parent = heads[pr.repo + "\n" + base], parent.id != pr.id
            else { continue }
            parents[pr.id] = parent
            children[parent.id, default: []].append(pr)
        }

        guard !parents.isEmpty else { return (pulls, [:], [:]) }
        var result: [Pull] = []
        var depths: [String: Int] = [:]

        func place(_ pr: Pull, _ depth: Int) {
            guard depths[pr.id] == nil else { return }
            depths[pr.id] = depth
            result.append(pr)
            for child in children[pr.id] ?? [] { place(child, depth + 1) }
        }

        for pr in pulls {
            // The first PR of a stack to appear brings the whole stack with it.
            var root = pr
            var seen: Set = [pr.id]
            while let parent = parents[root.id], seen.insert(parent.id).inserted { root = parent }
            place(root, 0)
        }

        return (result, parents, depths)
    }
}

extension GitHub {
    /// The open PRs below and above this one, the first to merge first. Empty when it stands alone.
    static func stack(_ pr: Pull, _ snapshot: Snapshot) async throws -> [StackedPull] {
        // A PR from a fork lives on a branch this repository doesn't have.
        let fork = snapshot.head.repo?.full_name.lowercased() != pr.repo.lowercased()
        var seen: Set = [pr.number]
        var below: [StackedPull] = []
        var base = snapshot.base.ref
        // ponytail: 10 steps each way, page through if a real stack is longer.
        while base != snapshot.base.repo?.default_branch, below.count < 10 {
            let candidates = try await open(pr.repo, "headRefName", base)
            guard let next = candidates.first(where: { !$0.isCrossRepository }), seen.insert(next.number).inserted
            else { break }
            below.insert(next, at: 0)
            base = next.baseRefName
        }

        var result = below
        for index in result.indices { result[index].depth = index }
        let own = StackedPull(
            number: pr.number,
            title: pr.title,
            headRefName: snapshot.head.ref,
            baseRefName: snapshot.base.ref,
            isCrossRepository: fork,
            depth: below.count
        )
        result.append(own)
        let onDefaultBranch = snapshot.head.ref == snapshot.base.repo?.default_branch
        var waiting = [own]
        if fork || onDefaultBranch { waiting = [] }
        var lookups = 0
        while let parent = waiting.popLast(), lookups < 10 {
            lookups += 1
            var children: [StackedPull] = []
            for var child in try await open(pr.repo, "baseRefName", parent.headRefName)
            where seen.insert(child.number).inserted {
                child.depth = parent.depth + 1
                children.append(child)
            }

            // Children go right under their parent, before its other relatives.
            if let row = result.firstIndex(where: { $0.number == parent.number }) {
                result.insert(contentsOf: children, at: row + 1)
            }

            waiting += children.filter { !$0.isCrossRepository }
        }

        if result.count == 1 { return [] }
        return result
    }

    private static func open(_ repo: String, _ field: String, _ branch: String) async throws -> [StackedPull] {
        struct Root: Decodable {
            struct Repository: Decodable {
                struct Pulls: Decodable { let nodes: [StackedPull] }
                let pullRequests: Pulls
            }

            let repository: Repository
        }

        let parts = repo.split(separator: "/").map(String.init)
        let root: Root = try await graph(
            """
            query($owner: String!, $name: String!, $branch: String!) {
              repository(owner: $owner, name: $name) {
                pullRequests(states: OPEN, \(field): $branch, first: 20) { nodes { number title headRefName baseRefName isCrossRepository } }
              }
            }
            """,
            ["owner": parts[0], "name": parts[1], "branch": branch]
        )
        return root.repository.pullRequests.nodes
    }
}
