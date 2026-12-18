import XCTest
@testable import PointerPopCore

/// A pointer sample: where it is, and when.
private typealias Sample = (point: CGPoint, time: TimeInterval)

/// Builds pointer samples for a back-and-forth motion (a triangle wave):
/// `strokes` sweeps of `length` points, each taking `strokeDuration` seconds,
/// sampled at `hz` like a real mouse.
private func zigzag(
    strokes: Int,
    length: Double,
    strokeDuration: Double,
    vertical: Bool = false,
    hz: Double = 120,
    startTime: TimeInterval = 0
) -> [Sample] {
    let origin = CGPoint(x: 500, y: 500)
    let perStroke = max(1, Int(strokeDuration * hz))
    var samples: [Sample] = [(origin, startTime)]
    var base = 0.0
    var t = startTime
    for stroke in 0..<strokes {
        let direction = stroke % 2 == 0 ? 1.0 : -1.0
        for step in 1...perStroke {
            t += 1 / hz
            let offset = base + direction * length * Double(step) / Double(perStroke)
            let point = vertical
                ? CGPoint(x: origin.x, y: origin.y + offset)
                : CGPoint(x: origin.x + offset, y: origin.y)
            samples.append((point, t))
        }
        base += direction * length
    }
    return samples
}

/// Feeds samples to the detector; returns the results in order.
private func feed(_ samples: [Sample], to detector: inout ShakeDetector) -> [Bool] {
    samples.map { detector.add($0.point, at: $0.time) }
}

final class ShakeDetectorTests: XCTestCase {

    func testDetectsFastBackAndForthShake() {
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 6, length: 100, strokeDuration: 0.1), to: &detector)
        XCTAssertTrue(results.contains(true), "a quick 6-stroke shake should be detected")
    }

    func testIgnoresTinyJitter() {
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 30, length: 10, strokeDuration: 0.05), to: &detector)
        XCTAssertFalse(results.contains(true), "10pt wiggles are hand tremor, not a shake")
    }

    func testIgnoresOutAndBackMovement() {
        // Move to something, overshoot, come back: only 2 direction changes.
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 3, length: 300, strokeDuration: 0.3), to: &detector)
        XCTAssertFalse(results.contains(true), "ordinary pointing must not trigger the effect")
    }

    func testIgnoresOneLongSweep() {
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 1, length: 3000, strokeDuration: 0.4), to: &detector)
        XCTAssertFalse(results.contains(true))
    }

    func testIgnoresSlowWavering() {
        // 7 direction changes, but one every half second: that is wandering, not shaking.
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 8, length: 100, strokeDuration: 0.5), to: &detector)
        XCTAssertFalse(results.contains(true))
    }

    func testDetectsVerticalShake() {
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 6, length: 100, strokeDuration: 0.1, vertical: true), to: &detector)
        XCTAssertTrue(results.contains(true))
    }

    func testStopsReportingOnceShakingStops() {
        var detector = ShakeDetector(config: .medium)
        let shake = zigzag(strokes: 6, length: 100, strokeDuration: 0.1)
        XCTAssertTrue(feed(shake, to: &detector).contains(true))

        let later = shake.last!.time + 2
        XCTAssertFalse(detector.add(CGPoint(x: 520, y: 500), at: later),
                       "two seconds after the last turn-around the shake is over")
    }

    func testHighSensitivityCatchesSmallerShakeThatMediumIgnores() {
        let smallShake = zigzag(strokes: 6, length: 40, strokeDuration: 0.1)
        var medium = ShakeDetector(config: .medium)
        var high = ShakeDetector(config: .high)
        XCTAssertFalse(feed(smallShake, to: &medium).contains(true))
        XCTAssertTrue(feed(smallShake, to: &high).contains(true))
    }

    func testLowSensitivityIgnoresShakeThatMediumCatches() {
        let gentleShake = zigzag(strokes: 5, length: 80, strokeDuration: 0.1)
        var medium = ShakeDetector(config: .medium)
        var low = ShakeDetector(config: .low)
        XCTAssertTrue(feed(gentleShake, to: &medium).contains(true))
        XCTAssertFalse(feed(gentleShake, to: &low).contains(true))
    }

    func testKeepsReportingWhileShakeContinues() {
        // Guard: the effect must stay up for as long as the user keeps shaking.
        var detector = ShakeDetector(config: .medium)
        let results = feed(zigzag(strokes: 20, length: 100, strokeDuration: 0.1), to: &detector)
        XCTAssertTrue(results.suffix(60).allSatisfy { $0 }, "still shaking after 2 seconds")
    }
}
