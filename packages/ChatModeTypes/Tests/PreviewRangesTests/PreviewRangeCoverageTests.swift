import PreviewRanges
import Testing

struct PreviewRangeCoverageTests {
    @Test func overlappingAdjacentAndEmptyCutsKeepOnlyUncoveredRuns() {
        let coverage = PreviewRangeCoverage([17..<21, 12..<14, 6..<10, 4..<8, 8..<8, 10..<11, -1..<2])
        #expect(coverage.subtract(from: 1..<18) == [2..<4, 11..<12, 14..<17])
        #expect(coverage.subtract(from: 5..<10).isEmpty)
        #expect(coverage.subtract(from: 2..<4) == [2..<4])
        #expect(coverage.subtract(from: 2..<2).isEmpty)
    }

    @Test func sweepMatchesPerOffsetCoverage() {
        let candidates = (0...6).flatMap { lower in (lower...6).map { lower..<$0 } }
        for a in candidates {
            for b in candidates {
                let edits = PreviewRangeCoverage([b, a])
                let source = 1..<5
                let remaining = edits.subtract(from: source)
                #expect(remaining.flatMap(Array.init) == source.filter { !a.contains($0) && !b.contains($0) })
            }
        }
    }
}
