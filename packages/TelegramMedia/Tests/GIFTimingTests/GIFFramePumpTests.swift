import GIFTiming
import XCTest

final class GIFFramePumpTests: XCTestCase {
    private final class Pump {
        var input: [GIFFrameStep<Int>]
        var clock: GIFLoopClock
        let duration: Double
        var acceptsFrames = true
        var canRestart = true
        var takeCount = 0
        var restarts = 0
        var waiting: [Bool] = []
        var frames: [Int?] = []
        var didWait: (() -> Void)?

        init(_ input: [GIFFrameStep<Int>], duration: Double = 0) {
            self.input = input
            self.duration = duration
            clock = GIFLoopClock(duration: duration)
        }

        func run() -> Bool {
            GIFFramePump.drain(ready: { !self.clock.ended && self.acceptsFrames }, take: {
                self.takeCount += 1
                return self.input.isEmpty ? .waiting : self.input.removeFirst()
            }, setWaiting: {
                self.waiting.append($0)
                if $0 { self.didWait?() }
            }, received: { self.frames.append($0) }, finish: { self.clock.finishDecoding() }, readyToLoop: { self.clock.readyToLoop }, restart: {
                self.restarts += 1
                guard self.canRestart else { return false }
                self.clock.stop()
                self.clock = GIFLoopClock(duration: self.duration)
                return true
            })
        }
    }

    func testWaitingArmsBeforeLookingForAnArrival() {
        let pump = Pump([.waiting], duration: 10)
        pump.didWait = { [weak pump] in pump?.input.append(contentsOf: [.value(7), .value(nil), .end]) }
        XCTAssertTrue(pump.run())
        XCTAssertEqual(pump.takeCount, 4)
        XCTAssertEqual(pump.frames, [7, nil])
        XCTAssertEqual(pump.waiting, [true, false, false, false])
        XCTAssertEqual(pump.restarts, 0)
    }

    func testDoubleWaitReturnsWithoutRestartAndNextWakeDrains() {
        let pump = Pump([.waiting, .waiting], duration: 10)
        XCTAssertTrue(pump.run())
        XCTAssertEqual(pump.takeCount, 2)
        XCTAssertEqual(pump.waiting, [true])
        pump.input = [.value(1), .end]
        XCTAssertTrue(pump.run())
        XCTAssertEqual(pump.frames, [1])
        XCTAssertEqual(pump.waiting, [true, false, false])
    }

    func testBackpressureAndAtMostOneImmediateLoopPerCall() {
        let pump = Pump([.value(1), .end, .value(2), .end, .value(3)])
        pump.acceptsFrames = false
        XCTAssertTrue(pump.run())
        XCTAssertEqual(pump.takeCount, 0)
        pump.acceptsFrames = true
        XCTAssertTrue(pump.run())
        XCTAssertEqual(pump.frames, [1, 2])
        XCTAssertEqual(pump.restarts, 1)
        XCTAssertTrue(pump.run())
        XCTAssertEqual(pump.frames, [1, 2, 3])
        XCTAssertEqual(pump.restarts, 2)
    }

    func testDecoderAndRestartFailuresAreDistinctFromWaiting() {
        let decoder = Pump([.waiting, .failed, .value(1)])
        XCTAssertFalse(decoder.run())
        XCTAssertEqual(decoder.takeCount, 2)
        XCTAssertEqual(decoder.waiting, [true, false])
        XCTAssertEqual(decoder.restarts, 0)

        let restart = Pump([.end, .value(1)])
        restart.canRestart = false
        XCTAssertFalse(restart.run())
        XCTAssertEqual(restart.takeCount, 1)
        XCTAssertEqual(restart.restarts, 1)
    }
}
