import FolderIconRules
import XCTest

final class FolderIconRulesTests: XCTestCase {
    func testReadTakesPriorityOverMutedForAllCategories() {
        let combinations: [(Bool, Bool, ChatListFilterType)] = [
            (false, false, .generic), (false, true, .unmuted),
            (true, false, .unread), (true, true, .unread),
        ]
        for (read, muted, expected) in combinations {
            XCTAssertEqual(FolderIconPolicy.classify(.all, includesPeers: false, excludesRead: read, excludesMuted: muted), expected)
        }
    }

    func testNamedCategoriesAndManualIncludes() {
        let cases: [(FolderIconPolicy.Category, ChatListFilterType)] = [
            (.all, .unread), (.channels, .channels), (.groups, .groups), (.bots, .bots),
            (.contacts, .contacts), (.nonContacts, .nonContacts), (.other, .generic),
        ]
        for (category, expected) in cases {
            XCTAssertEqual(FolderIconPolicy.classify(category, includesPeers: false, excludesRead: true, excludesMuted: true), expected)
            XCTAssertEqual(FolderIconPolicy.classify(category, includesPeers: true, excludesRead: true, excludesMuted: true), .generic)
        }
    }

    func testCustomEmojiOverridesTheDefaultWithoutLosingItsValue() {
        let defaults: [(ChatListFilterType, FolderEmoticon)] = [
            (.generic, .folder), (.unmuted, .unmuted), (.unread, .unread), (.channels, .channels),
            (.groups, .groups), (.bots, .bots), (.contacts, .personal), (.nonContacts, .personal),
        ]
        for (type, expected) in defaults {
            XCTAssertEqual(FolderIconPolicy.emoticon(for: type, custom: nil), expected)
            XCTAssertEqual(FolderIconPolicy.emoticon(for: type, custom: "👨‍💼").iconName, "Icon_Sidebar_Work")
        }
        XCTAssertEqual(FolderIconPolicy.emoticon(for: .bots, custom: "🔥").emoji, "🔥")
        XCTAssertEqual(FolderIconPolicy.emoticon(for: .bots, custom: "🔥").iconName, "Icon_Sidebar_Folder")
        XCTAssertEqual(FolderIconPolicy.emoticon(for: .bots, custom: "").emoji, "")
    }

    func testBuiltInEmojiAndSidebarAssetAgree() {
        for emoticon: FolderEmoticon in [.allChats, .groups, .read, .personal, .unmuted, .unread, .channels, .bots, .folder] {
            guard let emoji = emoticon.emoji else { return XCTFail("Missing built-in emoji") }
            XCTAssertEqual(emoticon.iconName, FolderEmoticon.emoji(emoji).iconName)
        }
    }
}
