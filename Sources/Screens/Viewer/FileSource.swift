import AppKit

enum FileSource: Hashable {
    case github(String, String)
    case local(URL)
    static let ignoredFolders: Set<String> = [
        "node_modules", ".build", ".next", ".venv", ".cache", "__pycache__", "DerivedData",
    ]

    func entries(path: String, tree: String?, recursive: Bool) async throws -> [Entry] {
        switch self {
        case let .github(repo, commit):
            return try await GitHub.directory(repo, commit: commit, tree: tree, recursive: recursive)
        case let .local(root):
            let task = Task.detached(priority: .userInitiated) {
                try Self.localEntries(root, path: path, recursive: recursive)
            }

            return try await withTaskCancellationHandler(
                operation: { try await task.value },
                onCancel: { task.cancel() }
            )
        }
    }

    private static func localEntries(_ root: URL, path: String, recursive: Bool) throws -> [Entry] {
        let directory = try Self.child(root, path)
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
        let prefix = directory.pathComponents.count
        var options: FileManager.DirectoryEnumerationOptions = []
        if !recursive { options.insert(.skipsSubdirectoryDescendants) }
        var failure: Error?
        guard
            let files = FileManager.default.enumerator(
                at: directory,
                includingPropertiesForKeys: Array(keys),
                options: options,
                errorHandler: { _, error in
                    failure = error
                    return false
                }
            )
        else { throw ReviewError("Couldn’t open this folder.") }
        var items: [Entry] = []
        for case let url as URL in files {
            try Task.checkCancellation()
            if url.lastPathComponent == ".git" || (recursive && ignoredFolders.contains(url.lastPathComponent)) {
                files.skipDescendants()
                continue
            }

            let info = try url.resourceValues(forKeys: keys)
            if info.isSymbolicLink == true {
                files.skipDescendants()
                continue
            }

            let folder = info.isDirectory == true
            if folder && recursive { continue }
            if !folder && info.isRegularFile != true { continue }
            let relative = url.pathComponents.dropFirst(prefix).joined(separator: "/")
            var type = "blob"
            if folder { type = "tree" }
            items.append(Entry(path: relative, type: type, sha: nil, size: nil))
        }

        if let failure { throw failure }
        if recursive { return items }
        return items.sorted(by: Entry.ordered)
    }

    static func localTabs(_ files: [Entry], in root: URL) async -> [Entry] {
        files.filter { entry in
            guard let url = try? child(root, entry.path) else { return false }
            return (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
        }
    }

    private static func child(_ root: URL, _ path: String) throws -> URL {
        let url = root.appending(path: path).standardizedFileURL
        guard url.pathComponents.starts(with: root.pathComponents),
            url.resolvingSymlinksInPath().path == url.path
        else { throw ReviewError("This path is outside the selected folder.") }
        return url
    }

    func preview(path: String, sha: String?, style: CodeStyle, cache: PreviewCache) async throws -> NSAttributedString {
        let key: NSString
        let code: String
        switch self {
        case let .github(repo, _):
            guard let sha else { throw ReviewError("Missing file revision.") }
            key = "\(style.key):\(repo):\(sha)" as NSString
            if let hit = cache.files.object(forKey: key) { return hit }
            code = try await GitHub.file(repo, sha: sha)
        case let .local(root):
            let url = try Self.child(root, path)
            let info = try url.resourceValues(forKeys: [.isRegularFileKey, .contentModificationDateKey, .fileSizeKey])
            guard info.isRegularFile == true else { throw ReviewError("This is not a regular file.") }
            let stamp = info.contentModificationDate?.timeIntervalSinceReferenceDate
            key = "\(style.key):\(stamp ?? 0):\(info.fileSize ?? 0):\(url.path)" as NSString
            if stamp != nil, let hit = cache.files.object(forKey: key) { return hit }
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: 2_000_001) ?? Data()
            guard data.count <= 2_000_000 else { throw ReviewError("Files over 2 MB are skipped.") }
            guard !data.contains(0), let text = String(data: data, encoding: .utf8) else {
                throw ReviewError("This file is binary or isn’t UTF-8 text.")
            }

            code = text
        }

        try Task.checkCancellation()
        let styled = NSMutableAttributedString(attributedString: Syntax.paint(code, style: style))
        let spacing = NSMutableParagraphStyle()
        spacing.minimumLineHeight = CGFloat(style.size + 8)
        spacing.paragraphSpacing = (CGFloat(style.size) * (style.spacing - 1.3)).rounded()
        styled.addAttribute(.paragraphStyle, value: spacing, range: NSRange(location: 0, length: styled.length))
        try Task.checkCancellation()
        cache.files.setObject(styled, forKey: key, cost: styled.length * 16)
        return styled
    }
}
