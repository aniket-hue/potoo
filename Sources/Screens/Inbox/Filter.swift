import Foundation

enum Order: String, Codable, CaseIterable {
    case updated = "Updated", newest = "Newest", oldest = "Oldest", discussed = "Most comments"

    var field: String {
        switch self {
        case .updated: return "updated"
        case .newest, .oldest: return "created"
        case .discussed: return "comments"
        }
    }
}

struct Filter: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var text = ""
    var state = "open"
    var conditions: [Condition] = []
    var order = Order.updated
    var local: [Condition] { conditions.filter(\.spec.local) }

    private var statusWords: String {
        switch state {
        case "open": return "is:open draft:false"
        case "draft": return "is:open draft:true"
        case "closed": return "is:closed is:unmerged"
        case "merged": return "is:merged"
        default: return ""
        }
    }

    var query: String {
        var typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // The status menu always wins, so its label never lies about the rows. Any state leaves typed words alone.
        if !statusWords.isEmpty { typed = Self.split(text).rest }
        let clauses = conditions.filter { !$0.spec.local }.map(\.clause)
        let parts = [typed, statusWords] + clauses
        return parts.filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Takes typed status words such as `is:closed` out of the text. Quoted text is never a status.
    private static func split(_ text: String) -> (hasStatus: Bool, rest: String) {
        let known = [
            "is:open", "is:closed", "is:merged", "is:unmerged", "is:draft", "state:open", "state:closed", "draft:true",
            "draft:false",
        ]
        var hasStatus = false
        var rest: [Substring] = []
        var quoted = false
        for word in text.split(whereSeparator: \.isWhitespace) {
            let plain = word.lowercased().drop { $0 == "-" }
            if !quoted && known.contains(String(plain)) {
                hasStatus = true
            } else {
                rest.append(word)
            }

            let quotes = word.filter { $0 == "\"" }.count
            if quotes % 2 == 1 { quoted.toggle() }
        }

        return (hasStatus, rest.joined(separator: " "))
    }

    /// A search typed elsewhere. One that names a status keeps it.
    static func search(_ text: String) -> Filter {
        if split(text).hasStatus { return Filter(text: text, state: "any") }
        return Filter(text: text, state: "open")
    }

    /// Open and Draft already decide about drafts, so a Drafts condition moves the menu instead of fighting it.
    mutating func settleDrafts() {
        guard state == "open" || state == "draft", let index = conditions.firstIndex(where: { $0.id == "draft" }) else {
            return
        }

        if conditions[index].value == "draft:true" { state = "draft" } else { state = "open" }
        conditions.remove(at: index)
    }

    mutating func choose(_ value: String) {
        state = value
        if value == "open" || value == "draft" { conditions.removeAll { $0.id == "draft" } }
    }

    /// GitHub's search can lag behind, so a PR that was just closed or marked ready is checked again here.
    func shows(_ pr: Pull) -> Bool {
        let merged = pr.pull_request?.merged_at != nil
        switch state {
        case "open": return pr.state == "open" && pr.isDraft != true
        case "draft": return pr.state == "open" && pr.isDraft == true
        case "closed": return pr.state == "closed" && !merged
        case "merged": return merged
        default: return true
        }
    }

    static let presets = [
        Filter(name: "My PRs", conditions: [Condition(id: "author", value: "author:@me")]),
        Filter(name: "To review", conditions: [Condition(id: "review-requested", value: "review-requested:@me")]),
        Filter(name: "Mentioned", conditions: [Condition(id: "mentions", value: "mentions:@me")]),
    ]
    static var toReview: Filter { presets[1] }

    /// How Settings remembers a filter: presets get a new id on every launch, so they go by name.
    var key: String {
        let isPreset = Self.presets.contains { $0.id == id }
        if isPreset { return name }
        return id.uuidString
    }

    /// The list Settings says to open first.
    static var starting: Filter {
        let key = UserDefaults.standard.string(forKey: "startFilter")
        return (presets + load()).first { $0.key == key } ?? presets[0]
    }

    static func load() -> [Filter] {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: "filters"),
            let filters = try? JSONDecoder().decode([Filter].self, from: data)
        {
            return filters.map { filter in
                var filter = filter
                filter.settleDrafts()
                return filter
            }
        }

        return (defaults.stringArray(forKey: "saved") ?? []).map { Filter(name: $0, text: $0, state: "any") }
    }
}
