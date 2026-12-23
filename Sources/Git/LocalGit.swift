import Foundation

struct Worktree: Identifiable, Equatable {
    let root: URL
    let branch: String?
    let head: String
    var id: String { root.path }
    var label: String { branch ?? "Detached · \(head.prefix(8))" }
}

actor LocalGit {
    static let shared = LocalGit()

    func worktrees(in folder: URL) throws -> [Worktree] {
        guard FileManager.default.fileExists(atPath: folder.appendingPathComponent(".git").path) else { return [] }
        let output = try run(folder, ["worktree", "list", "--porcelain", "-z"])
        var trees: [Worktree] = []
        for record in output.components(separatedBy: "\0\0") where !record.isEmpty {
            let lines = record.split(separator: "\0")
            guard let first = lines.first, first.hasPrefix("worktree /"),
                !lines.contains("bare"), !lines.contains(where: { $0.hasPrefix("prunable") }),
                let head = lines.first(where: { $0.hasPrefix("HEAD ") })
            else { continue }
            let root = URL(fileURLWithPath: String(first.dropFirst("worktree ".count)), isDirectory: true)
                .standardizedFileURL.resolvingSymlinksInPath()
            let branch = lines.first(where: { $0.hasPrefix("branch refs/heads/") })
                .map { String($0.dropFirst("branch refs/heads/".count)) }
            guard branch != nil || lines.contains("detached"),
                FileManager.default.fileExists(atPath: root.appendingPathComponent(".git").path)
            else { continue }
            trees.append(Worktree(root: root, branch: branch, head: String(head.dropFirst(5))))
        }

        guard trees.contains(where: { $0.id == folder.path }) else {
            throw ReviewError("This folder is no longer a registered worktree.")
        }

        return trees
    }

    /// Everything not committed yet: staged, unstaged and new files, compared with the last commit.
    func changes(in root: URL) throws -> [Change] {
        // A repository without commits is compared with git's own empty tree.
        var base = "HEAD"
        if (try? run(root, ["rev-parse", "--verify", "--quiet", "HEAD"])) == nil {
            base = "4b825dc642cb6eb9a060e54bf8d69288fbee4904"
        }

        // Spelled out, so personal git settings can't change the format. Code may be in any encoding.
        let output = try run(
            root,
            [
                "-c", "diff.suppressBlankEmpty=false", "diff", base, "--raw", "-p", "-z", "-M", "-U3", "--no-color",
                "--no-ext-diff", "--no-textconv",
                "--no-relative", "--submodule=short", "--",
            ],
            lossy: true
        )
        let new = try run(root, ["ls-files", "--others", "--exclude-standard", "-z"], lossy: true)
        return ChangeTree(
            try Self.parse(output) + Self.untracked(new.split(separator: "\0").map(String.init), in: root)
        ).changes
    }

    func branches(in folder: URL) throws -> [String] {
        let refs = try run(
            folder,
            ["for-each-ref", "--sort=-committerdate", "--format=%(refname:strip=2)", "refs/heads/"]
        )
        return refs.split(separator: "\n").map(String.init)
    }

    func checkout(_ branch: String, in tree: Worktree, repository: URL) throws {
        let registered = try worktrees(in: tree.root)
        guard !branch.isEmpty, !branch.hasPrefix("-"), registered.contains(tree),
            registered.contains(where: { $0.id == repository.path })
        else {
            throw ReviewError("The worktree or branch changed. Refresh and choose again.")
        }

        guard try run(tree.root, ["rev-parse", "--show-toplevel"]) == tree.id + "\n" else {
            throw ReviewError("Git points to a different folder. Reopen the worktree before switching branches.")
        }

        try run(tree.root, ["show-ref", "--verify", "--quiet", "refs/heads/" + branch])
        let status = try run(
            tree.root,
            ["status", "--porcelain=v1", "-z", "--untracked-files=normal", "--ignore-submodules=none"]
        )
        guard status.isEmpty else {
            throw ReviewError(
                "This worktree has uncommitted changes or untracked files. Commit or stash them before switching branches."
            )
        }

        try run(tree.root, ["switch", "--no-guess", "--no-overwrite-ignore", "--no-recurse-submodules", branch])
    }

    @discardableResult
    private func run(_ folder: URL, _ arguments: [String], lossy: Bool = false) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["--no-optional-locks", "-C", folder.path] + arguments
        var environment = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("GIT_") }
        // Never fall back to a parent repository if this worktree disappears.
        environment["GIT_CEILING_DIRECTORIES"] = folder.deletingLastPathComponent().path
        environment["GIT_TERMINAL_PROMPT"] = "0"
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        let output = Pipe()
        process.standardOutput = output
        // Keep diagnostics out of the machine-readable lists.
        let switching = arguments.first == "switch"
        if switching || arguments.first == "status" {
            process.standardError = output
        } else {
            process.standardError = FileHandle.nullDevice
        }

        try process.run()
        let data = try output.fileHandleForReading.readToEnd() ?? Data()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            if switching, !data.isEmpty {
                throw ReviewError(String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
            }

            throw ReviewError("Git couldn’t read \(folder.path). Check repository access and refresh.")
        }

        if lossy { return String(decoding: data, as: UTF8.self) }
        guard let text = String(data: data, encoding: .utf8) else {
            throw ReviewError("Git returned a file or branch name that isn’t UTF-8.")
        }

        return text
    }
}
