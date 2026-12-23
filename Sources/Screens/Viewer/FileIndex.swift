import Foundation

struct FileIndex {
    let files: [(path: String, entry: Entry)]

    nonisolated init(_ entries: [Entry]) async {
        var list: [(String, Entry)] = []
        for entry in entries where entry.type == "blob" {
            if Task.isCancelled { break }
            // Local folders were already filtered while listing. Only GitHub entries have a sha.
            if entry.sha != nil && Self.isIgnored(entry.path) { continue }
            list.append((entry.path.lowercased(), entry))
        }

        files = list
    }

    private nonisolated static func isIgnored(_ path: String) -> Bool {
        let folders = path.split(separator: "/").dropLast()
        return folders.contains { FileSource.ignoredFolders.contains(String($0)) }
    }

    nonisolated func search(_ term: String) async -> [Entry] {
        let needle = term.lowercased()
        if needle.isEmpty { return files.prefix(100).map(\.entry) }
        var names: [Entry] = []
        var paths: [Entry] = []
        for file in files {
            if Task.isCancelled { return [] }
            guard file.path.contains(needle) else { continue }
            if (file.path as NSString).lastPathComponent.contains(needle) {
                names.append(file.entry)
            } else {
                paths.append(file.entry)
            }
        }

        return names + paths
    }
}
