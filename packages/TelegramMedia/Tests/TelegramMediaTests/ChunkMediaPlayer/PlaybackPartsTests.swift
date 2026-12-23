import HLSPlayback
import MediaDecodeXPC
import Postbox
import SwiftSignalKit
import TelegramMediaPlayer
import XCTest
@testable import TelegramMedia

final class PlaybackPartsTests: XCTestCase {
    private var files: [TempBoxFile] = []
    override func tearDown() { files.forEach { TempBox.shared.dispose($0) }; files.removeAll(); super.tearDown() }

    private func part(_ start: Double, _ end: Double, clipped: Double? = nil) -> ChunkMediaPlayerPart {
        ensureTestTempBox()
        let file = TempBox.shared.tempFile(fileName: UUID().uuidString); files.append(file)
        return ChunkMediaPlayerPart(startTime: start, clippedStartTime: clipped, endTime: end, content: .init(file: file), codecName: "h264", offsetTime: start)
    }

    func testPausedSeekUsesIdleUpdatesAndOrderingPreservesParameters() {
        let source = StubPlayerSource(usePipe: true), ready = expectation(description: "Seek completed")
        let player = ChunkMediaPlayerV2(params: .init(useV2Reader: true), source: .custom(source), video: true, enableSound: false, onSeeked: { ready.fulfill() }, playerSurface: .init())
        player.seek(timestamp: 7, play: false)
        source.parts.putNext(.init(duration: 30, content: .parts([part(0, 2), part(10, 12)])))
        wait(for: [ready], timeout: 3)
        let initial = source.updateCount
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.6))
        XCTAssertLessThanOrEqual(source.updateCount - initial, 4)
        let idle = source.updateCount
        source.parts.putNext(.init(duration: 30, content: .parts([part(10, 12)])))
        XCTAssertGreaterThan(source.updateCount, idle); XCTAssertFalse(source.isPlaying)
        player.play(); XCTAssertTrue(source.isPlaying); player.pause()

        let first = part(0, 2), second = part(2, 4), overlap = part(2, 5)
        let input = ChunkMediaPlayerPartsState(duration: 10, content: .parts([second, first, overlap]), startNotBefore: 65, minimumPlayableDuration: 0.2)
        let ordered = ChunkMediaPlayerV2.orderedPartsState(input)
        guard case let .parts(parts) = ordered.content else { return XCTFail() }
        XCTAssertEqual(parts.map(\.id), [first.id, second.id, overlap.id])
        XCTAssertEqual(ordered.duration, input.duration); XCTAssertEqual(ordered.startNotBefore, input.startNotBefore)
        XCTAssertEqual(ordered.minimumPlayableDuration, input.minimumPlayableDuration)
        XCTAssertTrue(ChunkMediaPlayerV2.orderedPartsState(ordered) === ordered)
    }

    func testReaderUpdatesAndSoundDiscovery() {
        let first = part(0, 2), next = part(2, 4), repl = part(2, 4)
        let clipped = ChunkMediaPlayerPart(startTime: 2, clippedStartTime: 2.25, endTime: 4, content: next.content, codecName: next.codecName, offsetTime: next.offsetTime)
        func runSteps(_ steps: [([ChunkMediaPlayerPart]?, Bool, Bool?, Bool)]) -> ChunkMediaPlayerV2.PlaybackReaders {
            var r = ChunkMediaPlayerV2.PlaybackReaders()
            for (parts, sound, hasSound, exp) in steps {
                if let parts { XCTAssertEqual(r.update(parts, soundEnabled: sound, hasSound: hasSound), exp) } else { r.invalidate() }
            }
            return r
        }
        var r = runSteps([
            ([first], false, false, true), ([first], false, false, false),
            ([first, next], false, false, true), ([first, clipped], false, false, false),
        ])
        XCTAssertTrue(r.parts.last === next)
        for (parts, sound, hasSound, exp) in [([first, next], true, nil, true), ([first, next], true, nil, true), ([first, next], true, true, false), ([first, repl], true, true, true)] as [([ChunkMediaPlayerPart], Bool, Bool?, Bool)] {
            XCTAssertEqual(r.update(parts, soundEnabled: sound, hasSound: hasSound), exp)
        }
        XCTAssertTrue(r.parts.last === repl)
        XCTAssertTrue(r.update([repl], soundEnabled: true, hasSound: true)); XCTAssertEqual(r.parts.map(\.id), [repl.id])
        r.invalidate()
        for (parts, sound, hasSound, exp) in [([repl], true, true, true), ([repl], true, true, false), ([repl], false, true, true), ([next, first, clipped], false, true, true)] as [([ChunkMediaPlayerPart], Bool, Bool?, Bool)] {
            XCTAssertEqual(r.update(parts, soundEnabled: sound, hasSound: hasSound), exp)
        }
        XCTAssertEqual(r.parts.map(\.id), [first.id, next.id])
        XCTAssertTrue(r.update([], soundEnabled: false, hasSound: true)); XCTAssertTrue(r.parts.isEmpty)

        let d = runSteps([([], true, nil, true), ([], true, nil, false), ([first], true, nil, true), ([first], true, nil, true), ([], true, nil, true), ([], true, nil, false), (nil, true, nil, false), ([], true, nil, true), ([], true, nil, false), ([first], true, nil, true), ([first], true, true, false)])
        XCTAssertEqual(d.parts.map(\.id), [first.id])
        let s = runSteps([([first], true, nil, true), ([first], true, nil, true), ([first], true, false, false), ([next], true, false, true), ([next], true, false, false), (nil, true, false, false), ([next], true, false, true), ([], true, false, true)])
        XCTAssertTrue(s.parts.isEmpty)
    }

    func testClippingPreservesNativePartMetadata() throws {
        let first = part(0, 2), second = part(1.75, 4), third = part(4, 6, clipped: 5)
        let parts = ChunkMediaPlayerV2.partSelection.select([first, second, third], at: 1.5, isPlaying: true).parts
        XCTAssertEqual(parts.map(\.id), [first.id, second.id, third.id])
        XCTAssertTrue(parts.first === first)
        let clipped = try XCTUnwrap(parts.dropFirst().first)
        XCTAssertEqual(clipped.clippedStartTime, 2)
        XCTAssertEqual(clipped.offsetTime, second.offsetTime)
        XCTAssertEqual(clipped.codecName, second.codecName)
        XCTAssertTrue(clipped.content === second.content)
        XCTAssertNil(parts.last?.clippedStartTime)
        XCTAssertNil(second.clippedStartTime)
        XCTAssertEqual(third.clippedStartTime, 5)
    }

    func testIsolatedReaderClosesStreamAndReportsMissingTrackOnReadFailure() throws {
        final class FailingReadStream: IsolatedMediaReaderStream {
            let info: MediaDecodeInfo; let readError: MediaDecodeError; var closeCount = 0
            init(info: MediaDecodeInfo, readError: MediaDecodeError) { self.info = info; self.readError = readError }
            func read(completion: @escaping (Result<MediaDecodeOutput?, MediaDecodeError>) -> Void) { completion(.failure(readError)) }
            func seek(toSeconds seconds: Double, preferredTimescale: Int32, completion: @escaping (Bool) -> Void) { completion(true) }
            func setStateHandler(_ handler: @escaping (MediaDecodeStreamState) -> Void) {}
            func close() { closeCount += 1 }
        }
        let wire = MediaDecodeWire.encode([0, 0, 44100, 2, 1, 1, Int64(bitPattern: Double(0).bitPattern), Int64(bitPattern: Double(1).bitPattern)])
        let stream = FailingReadStream(info: try XCTUnwrap(MediaDecodeInfo(wire: wire)), readError: .missingTrack)
        let queue = Queue(name: "test-isolated-chunk-reader"), ready = expectation(description: "Reader updated"); ready.assertForOverFulfill = false
        var reader: IsolatedChunkMediaDataReader?, result: MediaDataReaderReadSampleBufferResult?, hasAudio = true, closed = 0
        queue.async {
            reader = IsolatedChunkMediaDataReader(queue: queue, isVideo: false, startAt: 0, appliesContentFilter: false, updated: {
                guard let current = reader else { return }
                let next = current.readSampleBuffer()
                if case .waitingForMoreData = next { return }
                result = next; hasAudio = current.hasAudio; closed = stream.closeCount; ready.fulfill()
            }, open: { c in DispatchQueue.global().async { c(.success(stream)) } })
        }
        wait(for: [ready], timeout: 2); queue.sync { reader = nil }
        guard case .endOfStream? = result else { return XCTFail("Expected .endOfStream, got \(String(describing: result))") }
        XCTAssertEqual(closed, 1); XCTAssertFalse(hasAudio)
    }
}
