import XCTest
@testable import ChatDrawnRows

final class ChatQuoteTextRangeTests: XCTestCase {
    func testUsesTheFirstMatchWithoutAnOffset() {
        XCTAssertEqual(chatQuoteTextRange(in: "cat and cat", substitutions: [], text: "cat", offset: nil),
                       NSRange(location: 0, length: 3))
    }

    func testUsesAnExactOrNearestMatchWithAnOffset() {
        let shown = "cat and cat"
        for offset in [7, 8, 13] {
            XCTAssertEqual(chatQuoteTextRange(in: shown, substitutions: [], text: "cat", offset: offset),
                           NSRange(location: 8, length: 3))
        }
        XCTAssertEqual(chatQuoteTextRange(in: shown, substitutions: [], text: "cat", offset: 1),
                       NSRange(location: 0, length: 3))
    }

    func testSearchUsesUTF16OffsetsAfterAnEmoji() {
        XCTAssertEqual(chatQuoteTextRange(in: "🎈 cat 🎈 cat", substitutions: [], text: "cat", offset: 10),
                       NSRange(location: 10, length: 3))
    }

    func testOriginalEmojiMapsToTheWholeDisplayedReplacement() {
        let shown = "x ⭐ y"
        let substitutions = [(range: NSRange(location: 2, length: 1), original: "👍🏽")]
        XCTAssertEqual(chatQuoteTextRange(in: shown, substitutions: substitutions, text: "👍🏽", offset: 2),
                       NSRange(location: 2, length: 1))
        XCTAssertEqual(chatQuoteTextRange(in: shown, substitutions: substitutions, text: "y", offset: 7),
                       NSRange(location: 4, length: 1))
    }

    func testMatchesAcrossReplacementsOfDifferentLengths() {
        let shown = "x ⭐ / 🫧 y"
        let substitutions = [
            (range: NSRange(location: 2, length: 1), original: "😀"),
            (range: NSRange(location: 6, length: 2), original: "!"),
        ]
        XCTAssertEqual(chatQuoteTextRange(in: shown, substitutions: substitutions, text: "😀 / !", offset: 2),
                       NSRange(location: 2, length: 6))
        XCTAssertEqual(chatQuoteTextRange(in: shown, substitutions: substitutions, text: "y", offset: 9),
                       NSRange(location: 9, length: 1))
    }

    func testReturnsNoRangeForAnEmptyOrMissingQuote() {
        XCTAssertNil(chatQuoteTextRange(in: "hello", substitutions: [], text: "", offset: 0))
        XCTAssertNil(chatQuoteTextRange(in: "hello", substitutions: [], text: "bye", offset: 0))
    }
}
