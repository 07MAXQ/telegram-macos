/// Tracks continuity in sample counts; the adapter owns exact timestamp arithmetic and buffer retiming.
package struct ChunkAudioTimeline<Timestamp> {
    private let sampleRate: Int32
    private let anchor: Timestamp
    private var nextSampleOffset: Int64

    private init(sampleRate: Int32, anchor: Timestamp, nextSampleOffset: Int64) {
        self.sampleRate = sampleRate
        self.anchor = anchor
        self.nextSampleOffset = nextSampleOffset
    }

    package static func append(
        to state: inout Self?, timestamp: Timestamp, sampleCount: Int64, sampleRate: Double,
        expectedTimestamp: (Timestamp, Int64, Int32) -> Timestamp,
        deltaSeconds: (Timestamp, Timestamp) -> Double,
        align: (Timestamp) -> Bool
    ) {
        let roundedRate = sampleRate.rounded()
        guard sampleCount > 0, sampleRate.isFinite, roundedRate > 0, roundedRate <= Double(Int32.max),
              abs(sampleRate - roundedRate) < 0.001 else {
            state = nil
            return
        }
        let rate = Int32(roundedRate)
        let newRun = Self(sampleRate: rate, anchor: timestamp, nextSampleOffset: sampleCount)
        guard var current = state, current.sampleRate == rate else {
            state = newRun
            return
        }

        let expected = expectedTimestamp(current.anchor, current.nextSampleOffset, rate)
        let delta = deltaSeconds(timestamp, expected)
        guard delta.isFinite, abs(delta) <= 2.0 / 1000.0, align(expected) else {
            state = newRun
            return
        }
        let (offset, overflow) = current.nextSampleOffset.addingReportingOverflow(sampleCount)
        if overflow {
            state = newRun
        } else {
            current.nextSampleOffset = offset
            state = current
        }
    }
}
