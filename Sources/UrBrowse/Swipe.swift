import Foundation

enum SwipeDirection: String { case left, right, up, down }

/// Three-finger swipe from raw trackpad touches. Positions are in trackpad widths on both axes, y up.
struct SwipeRecognizer {
    static let fingers = 3
    let distance: CGFloat
    private var start: [AnyHashable: CGPoint] = [:]
    private var done = false

    init(distance: CGFloat) { self.distance = distance }

    /// Feed the fingers that are on the trackpad now. Returns a direction once per gesture.
    mutating func update(_ touches: [AnyHashable: CGPoint]) -> SwipeDirection? {
        if touches.isEmpty { done = false }
        guard distance > 0, !done, touches.count == Self.fingers else { start = [:]; return nil }
        guard Set(start.keys) == Set(touches.keys) else { start = touches; return nil }
        let travel = touches.reduce(into: CGPoint.zero) { sum, touch in
            sum.x += touch.value.x - start[touch.key]!.x
            sum.y += touch.value.y - start[touch.key]!.y
        }
        let dx = travel.x / CGFloat(Self.fingers), dy = travel.y / CGFloat(Self.fingers)
        guard max(abs(dx), abs(dy)) >= distance else { return nil }
        done = true
        if abs(dx) > abs(dy) { return dx > 0 ? .right : .left }
        return dy > 0 ? .up : .down
    }
}
