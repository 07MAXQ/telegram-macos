import ChunkAudioTiming
import XCTest

final class ChunkAudioTimelineTests: XCTestCase {
    private typealias Timeline = ChunkAudioTimeline<Int64>

    // Millisecond timestamps at 1 kHz; retain integer samples so boundaries are exact.
    private func append(_ state: inout Timeline?, at timestamp: Int64, count: Int64 = 10,
                        rate: Double = 1_000, acceptsAlignment: Bool = true) -> Int64? {
        var result: Int64?
        Timeline.append(to: &state, timestamp: timestamp, sampleCount: count, sampleRate: rate,
                        expectedTimestamp: { anchor, offset, _ in anchor + offset },
                        deltaSeconds: { Double($0 - $1) / 1_000 }, align: {
            result = $0
            return acceptsAlignment
        })
        return result
    }

    func testTwoMillisecondToleranceDoesNotShiftTheAnchor() {
        var state: Timeline?
        XCTAssertNil(append(&state, at: 100))
        XCTAssertEqual(append(&state, at: 112), 110)
        XCTAssertEqual(append(&state, at: 118), 120)
        XCTAssertEqual(append(&state, at: 130), 130)
    }

    func testLargeDiscontinuityStartsANewRun() {
        var state: Timeline?
        XCTAssertNil(append(&state, at: 100))
        XCTAssertNil(append(&state, at: 113))
        XCTAssertEqual(append(&state, at: 124), 123)
    }

    func testInvalidRateOrCountClearsTheRunAndRateChangeReanchors() {
        for rate in [Double.nan, .infinity, 0, -1, 1_000.01, Double(Int32.max) + 1] {
            var state: Timeline?
            XCTAssertNil(append(&state, at: 100))
            XCTAssertNil(append(&state, at: 110, rate: rate))
            XCTAssertNil(state)
        }
        var state: Timeline?
        XCTAssertNil(append(&state, at: 100))
        XCTAssertNil(append(&state, at: 110, count: 0))
        XCTAssertNil(state)
        XCTAssertNil(append(&state, at: 100))
        XCTAssertEqual(append(&state, at: 111, rate: 1_000.0005), 110)
        XCTAssertNil(append(&state, at: 121, rate: 2_000))
    }

    func testAlignmentFailureStartsAtUnmodifiedTimestamp() {
        var state: Timeline?
        XCTAssertNil(append(&state, at: 100))
        XCTAssertEqual(append(&state, at: 111, acceptsAlignment: false), 110)
        XCTAssertEqual(append(&state, at: 122), 121)
    }

    func testOverflowReanchorsAfterAcceptingCurrentBuffer() {
        var state: Timeline?
        XCTAssertNil(append(&state, at: 0, count: .max))
        XCTAssertEqual(append(&state, at: .max, count: 1), .max)
        // Observe the new anchor and its small offset without adding to Int64.max.
        Timeline.append(to: &state, timestamp: 0, sampleCount: 1, sampleRate: 1_000,
                        expectedTimestamp: { anchor, offset, _ in
            XCTAssertEqual(anchor, .max)
            XCTAssertEqual(offset, 1)
            return 0
        }, deltaSeconds: { _, _ in .nan }, align: { _ in XCTFail("Invalid delta must skip alignment"); return false })
        XCTAssertEqual(append(&state, at: 1), 1)
    }
}
