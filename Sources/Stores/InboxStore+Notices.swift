import SwiftUI

extension InboxStore {
    func loadNotices() async {
        guard Token.exists else { return }
        do {
            let latest = try await GitHub.notices()
            if Task.isCancelled { return }
            notices = latest
            noticeError = nil
        } catch {
            if !Task.isCancelled { noticeError = error.localizedDescription }
        }
    }

    func openNotice(_ notice: GitHubNotice, open: @escaping (Pull, String) -> Void) {
        guard notice.isPull, let number = notice.number else {
            NSWorkspace.shared.open(notice.page)
            markRead(notice)
            return
        }

        openingNotice = notice.id
        Task {
            defer {
                if openingNotice == notice.id { openingNotice = nil }
            }

            do {
                let pr = try await GitHub.pull(notice.repository.full_name, number)
                // Another click or page may have won while this one loaded.
                guard openingNotice == notice.id, showNotices, current == nil else { return }
                open(pr, notice.section)
                markRead(notice)
            } catch { noticeError = error.localizedDescription }
        }
    }

    func markRead(_ notice: GitHubNotice) {
        Task {
            do {
                try await GitHub.markRead(notice)
                notices?.removeAll { $0.id == notice.id }
            } catch { noticeError = error.localizedDescription }
        }
    }
}
