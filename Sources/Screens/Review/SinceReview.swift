import Foundation

/// Cuts a PR down to what changed after your last review.
/// It compares the PR's own patch then and now, so commits pulled in from main or a rebase don't count.
enum SinceReview {
    static func changes(_ now: [Change], before: [Change]) -> [Change] {
        let old = Dictionary(before.map { ($0.filename, $0) }, uniquingKeysWith: { first, _ in first })
        return now.compactMap { change in
            guard let was = old[change.filename] ?? change.previous_filename.flatMap({ old[$0] }) else { return change }
            if change.sha != nil && change.sha == was.sha { return nil }
            // Without both patches nothing can be ruled out, so show the whole file.
            guard let patch = change.patch, let earlier = was.patch else { return change }
            let cut = trim(patch, before: earlier)
            if cut.isEmpty { return nil }
            let lines = cut.split(separator: "\n")
            return Change(
                sha: change.sha,
                filename: change.filename,
                status: change.status,
                previous_filename: change.previous_filename,
                additions: lines.count { $0.hasPrefix("+") },
                deletions: lines.count { $0.hasPrefix("-") },
                patch: cut
            )
        }
    }

    /// The parts of a patch near a line that the earlier patch did not have, or near where one was taken back.
    /// Line numbers stay those of the whole PR, so comments land where GitHub expects them.
    static func trim(_ patch: String, before: String) -> String {
        let rows = PatchLine.parse(patch)
        let edits = rows.indices.filter { (rows[$0].left == nil) != (rows[$0].right == nil) }
        let old = PatchLine.parse(before).filter { ($0.left == nil) != ($0.right == nil) }.map(\.text)
        guard !edits.isEmpty else { return patch }
        let difference = edits.map { rows[$0].text }.difference(from: old)
        var added = Set<Int>(), removed = Set<Int>()
        for step in difference {
            switch step {
            case .insert(let offset, _, _): added.insert(offset)
            case .remove(let offset, _, _): removed.insert(offset)
            }
        }

        var marks = added
        var next = 0
        for index in old.indices {
            while added.contains(next) { next += 1 }
            // Nothing is left to show for a line taken back, so its neighbour stands in.
            if removed.contains(index) { marks.insert(min(next, edits.count - 1)) } else { next += 1 }
        }

        var keep = Set<Int>()
        for mark in marks {
            let row = edits[mark]
            for near in max(0, row - 3)...min(rows.count - 1, row + 3)
            where rows[near].hunk == rows[row].hunk && !rows[near].text.hasPrefix("@") {
                keep.insert(near)
            }
        }

        var result: [String] = []
        var part: [PatchLine] = []

        func finish() {
            let left = part.compactMap(\.left), right = part.compactMap(\.right)
            if !left.isEmpty || !right.isEmpty {
                // A side without lines still needs a number, and GitHub writes 0 lines there.
                result.append("@@ -\(left.first ?? 0),\(left.count) +\(right.first ?? 0),\(right.count) @@")
                result += part.map(\.text)
            }

            part = []
        }

        for index in rows.indices {
            if keep.contains(index) { part.append(rows[index]) } else { finish() }
        }

        finish()
        return result.joined(separator: "\n")
    }
}

/// Lockfiles and build output: rarely read, often huge.
func isGenerated(_ change: Change) -> Bool {
    let path = change.filename.lowercased()
    let name = (path as NSString).lastPathComponent
    let locks: Set = [
        "package-lock.json", "npm-shrinkwrap.json", "yarn.lock", "pnpm-lock.yaml", "bun.lock", "bun.lockb",
        "cargo.lock", "gemfile.lock",
        "poetry.lock", "uv.lock", "pipfile.lock", "composer.lock", "podfile.lock", "package.resolved", "go.sum",
        "flake.lock",
    ]
    if locks.contains(name) { return true }
    if [".min.js", ".min.css", ".js.map", ".css.map", ".pb.go", "_pb2.py", ".g.dart"].contains(where: name.hasSuffix) {
        return true
    }

    if name.contains(".generated.") { return true }
    let folders = path.split(separator: "/").dropLast()
    if folders.contains("__generated__") || folders.contains("node_modules") { return true }
    // Generators sign their files in the first lines.
    let top = (change.patch ?? "").prefix(600)
    return top.contains("@" + "generated") || top.contains("DO NOT EDIT")
}

/// The commit your last review from this Mac was about. GitHub can't tell a review of bare comments from a single comment.
enum LastReview {
    private static func key(_ pr: Pull) -> String { "reviewed." + pr.id }

    static func save(_ pr: Pull, sha: String) {
        UserDefaults.standard.set(["sha": sha, "date": Date()] as [String: Any], forKey: key(pr))
    }

    /// The newest of what this Mac sent and your reviews on GitHub that have a verdict or a summary.
    static func commit(_ pr: Pull, reviews: [Note], me: String?) -> String? {
        var newest: (sha: String, date: Date)?
        if let saved = UserDefaults.standard.dictionary(forKey: key(pr)), let sha = saved["sha"] as? String,
            let date = saved["date"] as? Date
        {
            newest = (sha, date)
        }

        for review in reviews where me != nil && review.user?.login.lowercased() == me?.lowercased() {
            guard let sha = review.commit, review.created_at > newest?.date ?? .distantPast else { continue }
            newest = (sha, review.created_at)
        }

        return newest?.sha
    }
}

extension GitHub {
    /// The PR's changes as they were at an older commit.
    static func changes(_ pr: Pull, base: String, at sha: String) async throws -> [Change] {
        // GitHub sends at most 300 files here. A missing one counts as new, so nothing is hidden by mistake.
        struct Comparison: Decodable { let files: [Change]? }
        let result: Comparison = try await run("repos/\(pr.repo)/compare/\(base)...\(sha)")
        return result.files ?? []
    }
}
