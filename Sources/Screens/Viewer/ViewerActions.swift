import SwiftUI

extension Viewer {
    func arrange() {
        let all = changes ?? []
        if filter.isEmpty {
            changeTree = ChangeTree(all)
        } else {
            changeTree = ChangeTree(all.filter { $0.filename.localizedCaseInsensitiveContains(filter) })
        }
    }

    /// Follows edits made in an editor or terminal for as long as the changes are on screen.
    // ponytail: asks git again every few seconds, FSEvents if that shows up in battery use.
    func watchChanges() async {
        guard enabled, diffing, let root = tree?.root else { return }
        while !Task.isCancelled {
            let start = ContinuousClock.now
            do {
                let found = try await LocalGit.shared.changes(in: root)
                guard !Task.isCancelled else { return }
                changesError = nil
                if found != changes { changes = found }
            } catch {
                guard !Task.isCancelled else { return }
                changesError = error.localizedDescription
            }

            // A huge repository gets longer breaks, so git never runs all the time.
            let pause = max(.seconds(3), (ContinuousClock.now - start) * 10)
            repeat {
                try? await Task.sleep(for: pause)
            } while !Task.isCancelled && !NSApp.occlusionState.contains(.visible)
        }
    }

    func openFile(_ file: Entry) {
        if !files.contains(where: { $0.path == file.path }) { files.append(file) }
        selected = file.path
        if diffing { showChanges = false }
        focus = false
    }

    func show(_ next: Worktree, in repo: Repository) {
        guard next.id != tree?.id, let index = repos.firstIndex(of: repo) else { return }
        if next.id == repo.id { repos[index].worktree = nil } else { repos[index].worktree = next.root }
    }

    func checkout(_ branch: String, in tree: Worktree, _ repo: Repository) {
        guard !switching else { return }
        switching = true
        Task {
            defer { switching = false }
            do {
                try await LocalGit.shared.checkout(branch, in: tree, repository: repo.folder)
            } catch { checkoutError = error.localizedDescription }

            checkoutVersion += 1
        }
    }

    func openFolders() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            let item = Repository(folder: url.standardizedFileURL.resolvingSymlinksInPath())
            if !repos.contains(where: { $0.id == item.id }) { repos.append(item) }
            selection = item.id
        }
    }

    func remove(_ item: Repository) {
        let active = item.id == repo?.id
        repos.removeAll { $0.id == item.id }
        if active { selection = repos.first?.id ?? "" }
    }

    func close(_ file: Entry) {
        guard let index = files.firstIndex(where: { $0.path == file.path }) else { return }
        files.remove(at: index)
        guard selected == file.path else { return }
        // The next tab takes its place, or the last one when there is no next.
        if files.indices.contains(index) {
            selected = files[index].path
        } else {
            selected = files.last?.path
        }
    }

    func load() async {
        previews = PreviewCache()
        error = nil
        gitError = nil
        // A refresh keeps what is on screen until the new state is in.
        if active?.root != repo?.root {
            tree = nil
            source = nil
            changes = nil
            changesError = nil
            changed = nil
            folded = []
        }

        if active?.id != repo?.id {
            filter = ""
            files = []
            selected = nil
        }

        active = repo
        guard let repo else { return }
        let folder = repo.folder
        do {
            let trees = try await LocalGit.shared.worktrees(in: folder)
            try Task.checkCancellation()
            tree = trees.first { $0.id == repo.root.path }
            if repo.worktree != nil, tree == nil, let index = repos.firstIndex(of: repo) {
                repos[index].worktree = nil
                return
            }

            let root = tree?.root ?? folder
            if !files.isEmpty {
                let existing = await FileSource.localTabs(files, in: root)
                try Task.checkCancellation()
                files = existing
                if !files.contains(where: { $0.path == selected }) { selected = files.first?.path }
            }

            source = .local(root)
        } catch {
            guard !Task.isCancelled else { return }
            tree = nil
            if repo.worktree != nil {
                self.error = error.localizedDescription
            } else {
                gitError = error.localizedDescription
                source = .local(folder)
            }
        }
    }
}
