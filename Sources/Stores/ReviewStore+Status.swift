import Foundation

extension ReviewStore {
    /// Checks for newer commits. The code may have moved on while this tab was hidden.
    func checkOutdated() async {
        guard let snapshot, let live = try? await GitHub.snapshot(pr), !Task.isCancelled else { return }
        outdated = live.head.sha != snapshot.head.sha
    }

    func loadStack() async {
        if let snapshot, let found = try? await GitHub.stack(pr, snapshot) { stack = found }
    }

    func loadStanding() async {
        do {
            let latest = try await GitHub.standing(pr)
            if !Task.isCancelled { standing = latest }
        } catch {
            if !Task.isCancelled { commentError = "Approve and merge are unavailable. Refresh to retry." }
        }
    }

    /// Reads the checks, and keeps reading while any of them runs.
    func watchChecks() async {
        // A restarted check still shows its old result for a few seconds.
        var patience = 0
        if checksRefresh > 0 { patience = 3 }
        while !Task.isCancelled {
            let wasRunning = checks?.contains { $0.state == .running } == true
            let latest: [PullCheck]
            do {
                latest = try await GitHub.checks(pr)
            } catch {
                if !Task.isCancelled { checksError = error.localizedDescription }
                return
            }

            if Task.isCancelled { return }
            checks = latest
            checksError = nil
            let running = latest.contains { $0.state == .running }
            // Merging may have opened up.
            if wasRunning && !running { await loadStanding() }
            guard running || patience > 0 else { return }
            var delay = 20
            if patience > 0 { delay = 5 }
            try? await Task.sleep(for: .seconds(delay))
            patience -= 1
        }
    }
}
