import Foundation

struct ReviewerGroup: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var members: Set<String> = []
}

func validHandle(_ text: String) -> String? {
    let handle = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard handle.range(of: #"^[a-z0-9][a-z0-9_-]*(/[a-z0-9][a-z0-9_.-]*)?$"#, options: .regularExpression) != nil else {
        return nil
    }

    return handle
}
