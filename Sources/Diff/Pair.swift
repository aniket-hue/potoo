import Foundation

struct Pair: Identifiable {
    let left: PatchLine?
    let right: PatchLine?
    var id: Int { left?.id ?? right!.id }

    static func make(_ lines: [PatchLine]) -> [Pair] {
        var result: [Pair] = []
        var i = 0
        while i < lines.count {
            if Task.isCancelled { return [] }
            let row = lines[i]
            let unchanged = (row.left == nil) == (row.right == nil)
            if unchanged {
                result.append(Pair(left: row, right: row))
                i += 1
                continue
            }

            let start = i
            while i < lines.count && lines[i].left != nil && lines[i].right == nil { i += 1 }
            let additions = i
            while i < lines.count && lines[i].left == nil && lines[i].right != nil { i += 1 }
            for offset in 0..<max(additions - start, i - additions) {
                var left: PatchLine?
                var right: PatchLine?
                if start + offset < additions { left = lines[start + offset] }
                if additions + offset < i { right = lines[additions + offset] }
                result.append(Pair(left: left, right: right))
            }
        }

        return result
    }
}
