import Foundation

struct Thread: Decodable {
    struct Comments: Decodable {
        struct Node: Decodable { let id: String }
        let nodes: [Node]
    }

    let id: String
    var isResolved: Bool
    let viewerCanResolve: Bool
    let comments: Comments
}
