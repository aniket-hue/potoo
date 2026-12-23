import Foundation

/// An inline comment that waits on this Mac until the whole review is sent.
struct PendingNote: Codable, Identifiable, Equatable {
    var id = UUID()
    let target: Target
    var body: String
}

/// The review being written for one PR. Saved on every change, so quitting Potoo doesn't lose it.
struct PendingReview: Codable, Equatable {
    /// The commit the comments were written on.
    var sha = ""
    var body = ""
    var notes: [PendingNote] = []

    var text: String { body.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isEmpty: Bool { notes.isEmpty && text.isEmpty }

    static func load(_ pr: Pull) -> PendingReview {
        guard let data = UserDefaults.standard.data(forKey: "review." + pr.id) else { return PendingReview() }
        return (try? JSONDecoder().decode(PendingReview.self, from: data)) ?? PendingReview()
    }

    func save(_ pr: Pull) {
        if isEmpty {
            UserDefaults.standard.removeObject(forKey: "review." + pr.id)
        } else if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "review." + pr.id)
        }
    }
}
