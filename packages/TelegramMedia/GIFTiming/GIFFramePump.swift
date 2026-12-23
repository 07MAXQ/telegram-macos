package enum GIFFrameStep<Frame> {
    case value(Frame?)
    case waiting
    case end
    case failed
}

// The caller serializes pumping and owns the decoder, clock, and display queue.
package enum GIFFramePump {
    package static func drain<Frame>(
        ready: () -> Bool,
        take: () -> GIFFrameStep<Frame>,
        setWaiting: (Bool) -> Void,
        received: (Frame?) -> Void,
        finish: () -> Void,
        readyToLoop: () -> Bool,
        restart: () -> Bool
    ) -> Bool {
        var restarted = false
        while true {
            while ready() {
                var next = take()
                if case .waiting = next {
                    // Arm the wake-up before rechecking the decoder so an arrival isn't lost.
                    setWaiting(true)
                    next = take()
                }
                switch next {
                case let .value(frame):
                    setWaiting(false)
                    received(frame)
                case .waiting:
                    return true
                case .end:
                    setWaiting(false)
                    finish()
                case .failed:
                    setWaiting(false)
                    return false
                }
            }
            guard !restarted, readyToLoop() else { return true }
            guard restart() else { return false }
            restarted = true
        }
    }
}
