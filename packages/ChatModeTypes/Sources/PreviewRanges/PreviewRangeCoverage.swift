package struct PreviewRangeCoverage {
    private let cuts: [Range<Int>]

    package init(_ ranges: [Range<Int>]) {
        cuts = ranges.filter { !$0.isEmpty }.sorted { $0.lowerBound < $1.lowerBound }
    }

    package func subtract(from range: Range<Int>) -> [Range<Int>] {
        var cursor = range.lowerBound
        var remaining: [Range<Int>] = []
        for cut in cuts where cut.upperBound > cursor {
            if cut.lowerBound >= range.upperBound { break }
            if cursor < cut.lowerBound { remaining.append(cursor..<cut.lowerBound) }
            cursor = cut.upperBound
            if cursor >= range.upperBound { break }
        }
        if cursor < range.upperBound { remaining.append(cursor..<range.upperBound) }
        return remaining
    }
}
