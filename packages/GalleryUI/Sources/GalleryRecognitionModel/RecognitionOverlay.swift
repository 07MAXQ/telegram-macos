import Foundation

package enum RecognitionOverlay {
    package static func normalizedPoint(_ point: CGPoint, in bounds: CGRect, flipped: Bool) -> CGPoint? {
        let size = bounds.size
        let x = point.x - bounds.origin.x, y = point.y - bounds.origin.y
        guard x >= 0, x < size.width, y >= 0, y < size.height else { return nil }
        return CGPoint(x: x / size.width, y: (flipped ? size.height - y : y) / size.height)
    }

    package static func request(_ blocks: [String]) -> (text: String, ranges: [Range<Int>]) {
        var offset = 0
        let ranges = blocks.map { block in
            let start = offset
            offset += block.utf16.count
            return start..<offset
        }
        return (blocks.joined(), ranges)
    }

    package static func translations(of blocks: [String], result: String, ranges: [Range<Int>]) -> [(index: Int, text: String)]? {
        guard !result.isEmpty, !ranges.isEmpty, ranges.count <= blocks.count else { return nil }
        let text = result as NSString
        var translations: [(Int, String)] = []
        for (index, range) in ranges.enumerated() {
            guard range.lowerBound >= 0, range.upperBound <= text.length else { return nil }
            let value = text.substring(with: NSRange(range))
            let original = blocks[index]
            if original != value, !original.trimmingCharacters(in: .decimalDigits).isEmpty {
                translations.append((index, value))
            }
        }
        return translations
    }
}
