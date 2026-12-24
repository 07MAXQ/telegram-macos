import Foundation
import XCTest
@testable import InputView

final class SpokenTextTests: XCTestCase {
    func testEmbeddedIconsAreNotSpoken() {
        let string = NSMutableAttributedString(string: "🤡 Durov")
        string.addAttribute(TextInputAttributes.embedded, value: NSNull(), range: NSMakeRange(0, ("🤡" as NSString).length))
        XCTAssertEqual(SpokenText.spokenText(string), "Durov")
        let iconOnly = NSMutableAttributedString(string: "🤡")
        iconOnly.addAttribute(TextInputAttributes.embedded, value: NSNull(), range: NSRange(location: 0, length: iconOnly.length))
        XCTAssertEqual(SpokenText.spokenText(iconOnly), "")
        XCTAssertEqual(SpokenText.spokenText(NSAttributedString(string: "🤡 party")), "🤡 party", "a real emoji typed as text stays spoken")
    }

    func testEmbeddedIconsWithSpokenTextAreSpoken() {
        let string = NSMutableAttributedString(string: "Balance\n🤡\u{2009}82,984")
        let icon = NSMakeRange(("Balance\n" as NSString).length, ("🤡" as NSString).length)
        string.addAttribute(TextInputAttributes.embedded, value: NSNull(), range: icon)
        string.addAttribute(SpokenText.spokenTextAttribute, value: "Stars", range: icon)
        XCTAssertEqual(SpokenText.spokenText(string), "Balance\nStars 82,984")
        let glued = NSMutableAttributedString(string: "🤡100")
        glued.addAttribute(TextInputAttributes.embedded, value: NSNull(), range: NSMakeRange(0, ("🤡" as NSString).length))
        glued.addAttribute(SpokenText.spokenTextAttribute, value: "Stars", range: NSMakeRange(0, ("🤡" as NSString).length))
        XCTAssertEqual(SpokenText.spokenText(glued), "Stars 100")
        let named = NSMutableAttributedString(string: "🤡 100 Stars")
        named.addAttribute(TextInputAttributes.embedded, value: NSNull(), range: NSMakeRange(0, ("🤡" as NSString).length))
        named.addAttribute(SpokenText.spokenTextAttribute, value: "Stars", range: NSMakeRange(0, ("🤡" as NSString).length))
        XCTAssertEqual(SpokenText.spokenText(named), "100 Stars")
        let inline = NSMutableAttributedString(string: "1612 🤡 for sale")
        inline.addAttribute(TextInputAttributes.embedded, value: NSNull(), range: NSMakeRange(5, ("🤡" as NSString).length))
        XCTAssertEqual(SpokenText.spokenText(inline), "1612 for sale")
    }

    func testEmbeddedCurrencyIsNotSuppressedByPartOfAnotherWord() {
        let icon = NSRange(location: 0, length: "🤡".utf16.count)
        XCTAssertEqual(SpokenText.spokenText("🤡 100 in Canton", embedded: [(icon, "TON")]), "TON 100 in Canton")
        XCTAssertEqual(SpokenText.spokenText("🤡 100 for Superstars", embedded: [(icon, "Stars")]), "Stars 100 for Superstars")
        XCTAssertEqual(SpokenText.spokenText("🤡 100 tonality", embedded: [(icon, "TON")]), "TON 100 tonality")
    }

    func testExplicitCurrencyTextIsNotRepeated() {
        let icon = NSRange(location: 0, length: "🤡".utf16.count)
        XCTAssertEqual(SpokenText.spokenText("🤡 100 ton.", embedded: [(icon, "TON")]), "100 ton.")
        XCTAssertEqual(SpokenText.spokenText("🤡 100TON", embedded: [(icon, "TON")]), "100TON")
    }
}
