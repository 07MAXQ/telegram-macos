public struct HLSPartSelection<Part> {
    private let start: KeyPath<Part, Double>
    private let clippedStart: KeyPath<Part, Double?>
    private let end: KeyPath<Part, Double>
    private let clip: (Part, Double?) -> Part

    public init(start: KeyPath<Part, Double>, clippedStart: KeyPath<Part, Double?>, end: KeyPath<Part, Double>, clip: @escaping (Part, Double?) -> Part) {
        (self.start, self.clippedStart, self.end, self.clip) = (start, clippedStart, end, clip)
    }

    public struct Selection {
        public let parts: [Part]
        let isPlaying: Bool
        let validFrom: Double
        let validUntil: Double
    }

    public func forSeek(_ selection: Selection, to target: Double, duration: Double) -> Selection {
        guard let end = selection.parts.last?[keyPath: end], end <= target, end < duration - 0.5 else { return selection }
        return Selection(parts: [], isPlaying: selection.isPlaying, validFrom: target, validUntil: selection.validUntil)
    }

    public func select(_ parts: [Part], at timestamp: Double, isPlaying: Bool, previous: Selection? = nil) -> Selection {
        if let previous, previous.isPlaying == isPlaying, timestamp >= previous.validFrom, timestamp < previous.validUntil {
            return previous
        }
        var selected: [Part] = []
        var validUntil = Double.infinity
        var earliestStart = 0.0
        for part in parts {
            let originalStart = part[keyPath: self.start], end = part[keyPath: self.end]
            let start = max(earliestStart, originalStart)
            guard start < end, timestamp < end + 0.5 else { continue }
            let isAhead = timestamp < start - 0.5
            if isAhead {
                validUntil = min(validUntil, start - 0.5)
                guard isPlaying, let last = selected.last, start <= last[keyPath: self.end] + 0.5 else { break }
            }

            validUntil = min(validUntil, end + 0.5)
            let clipped = start == originalStart ? nil : start
            if clipped == part[keyPath: clippedStart] {
                selected.append(part)
            } else {
                selected.append(clip(part, clipped))
            }
            if isAhead { break }
            earliestStart = end
        }
        return Selection(parts: selected, isPlaying: isPlaying, validFrom: timestamp, validUntil: validUntil)
    }

    public func playableBuffer(_ parts: [Part], at timestamp: Double) -> (duration: Double, end: Double?) {
        var duration = 0.0
        var end: Double?
        for part in parts {
            let partStart = part[keyPath: start], partEnd = part[keyPath: self.end]
            guard partStart < partEnd, timestamp < partEnd + 0.5 else { continue }
            if let end, end > timestamp {
                if partStart > end + 0.5 { break }
                guard partEnd > end else { continue }
                duration += partEnd - max(end, partStart)
            } else {
                if partStart > timestamp + 0.5 { break }
                guard partEnd > (end ?? 0) else { continue }
                duration = max(0, partEnd - max(timestamp, partStart))
            }
            end = partEnd
        }
        return (duration, end)
    }

    public func shouldBuffer(playableDuration: Double, minimumPlayableDuration: Double, hasStartedSinceSeek: Bool, startNotBefore: Double?, now: @autoclosure () -> Double) -> Bool {
        if playableDuration < minimumPlayableDuration { return true }
        guard !hasStartedSinceSeek, let startNotBefore else { return false }
        return now() < startNotBefore
    }
}
