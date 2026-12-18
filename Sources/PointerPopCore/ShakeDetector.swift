import CoreGraphics
import Foundation

/// How easily a shake is recognised.
public struct ShakeConfig: Equatable {
    /// Direction changes needed before it counts as a shake.
    public var reversals: Int
    /// Points the pointer must travel in one direction before a turn-around counts.
    /// This is what filters out hand tremor and small corrections.
    public var minStroke: Double
    /// All the direction changes must happen within this many seconds.
    public var window: TimeInterval

    public init(reversals: Int, minStroke: Double, window: TimeInterval) {
        self.reversals = reversals
        self.minStroke = minStroke
        self.window = window
    }

    /// Needs a deliberate, big shake. Hardest to trigger by accident.
    public static let low = ShakeConfig(reversals: 5, minStroke: 100, window: 0.8)
    public static let medium = ShakeConfig(reversals: 4, minStroke: 60, window: 0.8)
    /// Reacts to small, quick wiggles.
    public static let high = ShakeConfig(reversals: 3, minStroke: 30, window: 0.8)
}

/// Recognises "shaking the mouse": quick back-and-forth movement.
///
/// Feed it every pointer position. It has no AppKit dependency, so it can be
/// unit-tested with made-up samples.
public struct ShakeDetector {
    public var config: ShakeConfig
    private var x = AxisTracker()
    private var y = AxisTracker()

    public init(config: ShakeConfig = .medium) {
        self.config = config
    }

    /// Adds a pointer sample. Returns true while the pointer is shaking.
    public mutating func add(_ point: CGPoint, at time: TimeInterval) -> Bool {
        x.add(Double(point.x), at: time, minStroke: config.minStroke)
        y.add(Double(point.y), at: time, minStroke: config.minStroke)
        let since = time - config.window
        let reversals = max(x.reversals(since: since), y.reversals(since: since))
        return reversals >= config.reversals
    }
}

/// Counts direction changes along one axis, ignoring wiggles smaller than `minStroke`.
struct AxisTracker {
    private var direction = 0           // -1 moving down/left, +1 up/right, 0 not yet known
    private var extreme = 0.0           // furthest value reached in the current direction
    private var low = 0.0, high = 0.0   // range seen before a direction is known
    private var started = false
    private var reversalTimes: [TimeInterval] = []

    /// Number of direction changes that happened at or after `time`.
    func reversals(since time: TimeInterval) -> Int {
        reversalTimes.reduce(0) { $0 + ($1 >= time ? 1 : 0) }
    }

    mutating func add(_ value: Double, at time: TimeInterval, minStroke: Double) {
        switch direction {
        case 0:
            if !started { low = value; high = value; started = true }
            low = min(low, value)
            high = max(high, value)
            if value - low >= minStroke { direction = 1; extreme = value }
            else if high - value >= minStroke { direction = -1; extreme = value }
        case 1:
            if value > extreme { extreme = value }
            else if extreme - value >= minStroke { turn(to: -1, at: time, value) }
        default:
            if value < extreme { extreme = value }
            else if value - extreme >= minStroke { turn(to: 1, at: time, value) }
        }
    }

    private mutating func turn(to newDirection: Int, at time: TimeInterval, _ value: Double) {
        reversalTimes.append(time)
        // Keep memory bounded: a shake never needs more than the last few turns.
        if reversalTimes.count > 32 { reversalTimes.removeFirst(reversalTimes.count - 32) }
        direction = newDirection
        extreme = value
    }
}
