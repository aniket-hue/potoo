import SwiftUI

struct PullCheck: Identifiable {
    enum State: Int { case failed, running, passed, skipped }
    let id: String
    let name: String
    let detail: String
    let state: State
    let required: Bool
    let url: URL?
    /// GitHub Actions only. Other services keep their logs on their own site.
    let job: Int?
    let run: Int?

    var symbol: (name: String, tint: Color) {
        switch state {
        case .failed: return ("cancel", .coral)
        case .running: return ("pending", .amber)
        case .passed: return ("check-circle", .mint)
        case .skipped: return ("check-circle", .muted)
        }
    }
}
