import Foundation

extension GitHub {
    static func directory(_ repo: String, commit: String, tree: String?, recursive: Bool) async throws -> [Entry] {
        struct Commit: Decodable {
            struct Tree: Decodable { let sha: String }
            let tree: Tree
        }

        struct Directory: Decodable {
            let tree: [Entry]
            let truncated: Bool
        }

        let sha: String
        if let tree {
            sha = tree
        } else {
            let root: Commit = try await run("repos/\(repo)/git/commits/\(commit)")
            sha = root.tree.sha
        }

        var endpoint = "repos/\(repo)/git/trees/\(sha)"
        if recursive { endpoint += "?recursive=1" }
        let result: Directory = try await run(endpoint)
        guard !result.truncated else {
            throw ReviewError("GitHub truncated this tree. Browse individual folders instead.")
        }

        return result.tree.sorted(by: Entry.ordered)
    }

    static func file(_ repo: String, sha: String) async throws -> String {
        struct Blob: Decodable { let content: String }
        // Changed files lack size metadata. Allow room for base64 and JSON.
        let blob: Blob = try await run("repos/\(repo)/git/blobs/\(sha)", limit: 3_000_000)
        guard let data = Data(base64Encoded: blob.content, options: .ignoreUnknownCharacters),
            !data.contains(0), let code = String(data: data, encoding: .utf8)
        else {
            throw ReviewError("This file is binary or isn't UTF-8 text.")
        }

        guard data.count <= 2_000_000 else { throw ReviewError("Files over 2 MB are skipped.") }
        return code
    }
}
