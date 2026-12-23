import Foundation

struct Repository: Encodable, Identifiable, Equatable {
    let folder: URL
    var worktree: URL?
    var root: URL { worktree ?? folder }
    var id: String { folder.path }
    var name: String { folder.lastPathComponent }

    static func saved() -> [Repository] {
        // Older lists can include remote entries without a folder.
        struct Saved: Decodable {
            let folder: URL?
            let worktree: URL?
        }

        guard let data = UserDefaults.standard.data(forKey: "viewerRepos"),
            let entries = try? JSONDecoder().decode([Saved].self, from: data)
        else { return [] }
        return entries.compactMap { entry in
            guard let folder = entry.folder, folder.isFileURL else { return nil }
            return Repository(folder: folder, worktree: entry.worktree)
        }
    }
}
