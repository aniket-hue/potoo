import SwiftUI

// Use actual row positions because code wraps and threads sit between rows.
final class Gutter {
    /// One row on screen. A row that goes away may leave after its replacement came, so each one removes only itself.
    final class Spot {
        var frame: CGRect?
    }

    /// Where each line's code is on screen, without its line numbers.
    private var spots: [Target: Spot] = [:]

    func add(_ spot: Spot, at target: Target) { if spot.frame != nil { spots[target] = spot } }
    func remove(_ spot: Spot, at target: Target) { if spots[target] === spot { spots[target] = nil } }
    func frame(_ target: Target) -> CGRect? { spots[target]?.frame }

    private func distance(_ frame: CGRect, _ y: CGFloat) -> CGFloat {
        max(frame.minY - y, 0, y - frame.maxY)
    }

    /// The row at a height, on one side or on both.
    func row(at y: CGFloat, side: String?) -> (target: Target, frame: CGRect)? {
        closest(to: y) { side == nil || $0.side == side }
    }

    private func closest(to y: CGFloat, where matches: (Target) -> Bool) -> (target: Target, frame: CGRect)? {
        var best: (target: Target, frame: CGRect)?
        var shortest = CGFloat.infinity
        for (target, spot) in spots where matches(target) {
            guard let frame = spot.frame else { continue }
            let distance = distance(frame, y)
            if distance < shortest {
                best = (target, frame)
                shortest = distance
            }
        }

        return best
    }

    func range(from anchor: Target, drag: DragGesture.Value) -> Target {
        guard abs(drag.translation.height) > 3 else { return anchor }
        let row = closest(to: drag.location.y) { $0.side == anchor.side && $0.hunk == anchor.hunk }
        guard let end = row?.target, end.line != anchor.line else { return anchor }
        var result = anchor
        if end.line > anchor.line { result = end }
        result.start = min(anchor.line, end.line)
        return result
    }
}
