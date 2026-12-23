import XCTest
@testable import HLSPlayback

final class HLSPartSelectionTests: XCTestCase {
    private final class Part {
        let start: Double
        let end: Double
        let clipped: Double?
        init(_ start: Double, _ end: Double, _ clipped: Double? = nil) {
            (self.start, self.end, self.clipped) = (start, end, clipped)
        }
    }

    private let policy = HLSPartSelection<Part>(start: \.start, clippedStart: \.clipped, end: \.end) { Part($0.start, $0.end, $1) }

    func testBufferingAcrossGapsAndOverlaps() {
        let gap = [Part(0, 1), Part(2, 4), Part(4.5, 6), Part(6.51, 8)]
        let cases: [([Part], Double, Double, Double?)] = [
            ([Part(0, 2), Part(2, 2.5)], 1.6, 0.9, 2.5),
            ([Part(1, 2), Part(2.375, 3.125)], 2, 0.75, 3.125),
            ([Part(0, 2), Part(1, 3)], 0.5, 2.5, 3),
            ([Part(0, 4), Part(1, 2), Part(4, 6)], 0.5, 5.5, 6),
            (gap, 2.5, 3, 6), (gap, 8, 0, 8), (gap, 1.25, 0, 1), (gap, 9, 0, nil),
            ([Part(1, 1), Part(2, 1)], 0, 0, nil), ([], 0, 0, nil),
        ]
        for (parts, time, duration, end) in cases {
            let buffer = policy.playableBuffer(parts, at: time)
            XCTAssertEqual(buffer.duration, duration, accuracy: 0.000001)
            XCTAssertEqual(buffer.end, end)
        }
    }

    func testMinimumAndStartupDeadlineUseTheClockOnlyWhenNeeded() {
        var reads = 0
        func clock(_ time: Double) -> Double { reads += 1; return time }
        XCTAssertTrue(policy.shouldBuffer(playableDuration: 0.99, minimumPlayableDuration: 1, hasStartedSinceSeek: true, startNotBefore: nil, now: clock(8)))
        XCTAssertFalse(policy.shouldBuffer(playableDuration: 1, minimumPlayableDuration: 1, hasStartedSinceSeek: true, startNotBefore: 9, now: clock(8)))
        XCTAssertFalse(policy.shouldBuffer(playableDuration: 1, minimumPlayableDuration: 1, hasStartedSinceSeek: false, startNotBefore: nil, now: clock(8)))
        XCTAssertEqual(reads, 0)
        XCTAssertTrue(policy.shouldBuffer(playableDuration: 1, minimumPlayableDuration: 1, hasStartedSinceSeek: false, startNotBefore: 9, now: clock(9.nextDown)))
        XCTAssertFalse(policy.shouldBuffer(playableDuration: 1, minimumPlayableDuration: 1, hasStartedSinceSeek: false, startNotBefore: 9, now: clock(9)))
        XCTAssertEqual(reads, 2)
    }

    func testCacheReuseAtBothSidesOfEveryBoundary() throws {
        let parts = [Part(0, 2), Part(1, 1.5), Part(1.75, 4), Part(4, 6), Part(6.75, 8), Part(12, 14)]
        let before = policy.select(parts, at: 1, isPlaying: true)
        let reused = policy.select(parts, at: 1.25, isPlaying: true, previous: before)
        let clipped = try XCTUnwrap(reused.parts.last)
        XCTAssertEqual(clipped.clipped, 2)
        XCTAssertTrue(clipped === before.parts.last)
        var previous: HLSPartSelection<Part>.Selection?
        for playing in [true, false, true] {
            for boundary in [0.0, 1.5, 2.5, 3.5, 4.5, 6.25, 6.5, 8.5, 11.5, 14.5, 2.5, 1.5] {
                for time in [boundary.nextDown, boundary, boundary.nextUp] {
                    let selection = policy.select(parts, at: time, isPlaying: playing, previous: previous)
                    let fresh = policy.select(parts, at: time, isPlaying: playing)
                    XCTAssertEqual(selection.parts.map(\.start), fresh.parts.map(\.start))
                    XCTAssertEqual(selection.parts.map(\.clipped), fresh.parts.map(\.clipped))
                    previous = selection
                }
            }
        }
    }

    func testSeekPastLoadedTailWaitsUnlessNearEnd() {
        let first = Part(0, 2), next = Part(2, 4)
        for playing in [false, true] {
            let old = policy.select([first], at: 1.8, isPlaying: playing)
            for target in [2.0, 2.18] {
                let selected = policy.select([first], at: target, isPlaying: playing, previous: old)
                XCTAssertTrue(selected.parts.last === first)
                let waiting = policy.forSeek(selected, to: target, duration: 30)
                XCTAssertTrue(waiting.parts.isEmpty)
                XCTAssertTrue(policy.select([first], at: 1.95, isPlaying: playing, previous: waiting).parts.last === first)
                let withNext = policy.select([first, next], at: target, isPlaying: playing)
                XCTAssertTrue(policy.forSeek(withNext, to: target, duration: 30).parts.last === next)
                XCTAssertTrue(policy.forSeek(selected, to: target, duration: 2.2).parts.last === first)
                XCTAssertTrue(policy.forSeek(selected, to: target, duration: 0).parts.last === first)
            }
            XCTAssertTrue(policy.forSeek(old, to: 2.0.nextDown, duration: 30).parts.last === first)
        }
    }

    func testPlayingOnlyLooksAheadAcrossAShortGapAndPreservesInput() {
        let first = Part(0, 2), second = Part(1.75, 4), third = Part(4, 6, 5), last = Part(7, 9)
        let parts = [first, Part(1, 1.5), second, third, last]
        for (time, playing, starts) in [(1.0, false, [0.0]), (1.0, true, [0.0, 1.75]), (1.5, false, [0.0, 1.75]), (2.5, false, [1.75]), (5.0, true, [4.0]), (10.0, true, [])] {
            XCTAssertEqual(policy.select(parts, at: time, isPlaying: playing).parts.map(\.start), starts)
        }
        let selected = policy.select(parts, at: 1.5, isPlaying: true).parts
        XCTAssertTrue(selected.first === first)
        XCTAssertEqual(selected.map(\.clipped), [nil, 2, nil])
        XCTAssertNil(second.clipped)
        XCTAssertEqual(third.clipped, 5)
    }
}
