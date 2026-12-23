import FolderIconRules
import TelegramCore

public typealias FolderEmoticon = FolderIconRules.FolderEmoticon
public typealias ChatListFilterType = FolderIconRules.ChatListFilterType

public final class FolderIcon {
    public let emoticon: FolderEmoticon

    public init(emoticon: FolderEmoticon) {
        self.emoticon = emoticon
    }
}

public func chatListFilterType(_ filter: ChatListFilter) -> ChatListFilterType {
    guard case let .filter(_, _, _, data) = filter else { return .generic }
    let category: FolderIconPolicy.Category
    switch data.categories {
    case .all: category = .all
    case .channels: category = .channels
    case .groups: category = .groups
    case .bots: category = .bots
    case .contacts: category = .contacts
    case .nonContacts: category = .nonContacts
    default: category = .other
    }
    return FolderIconPolicy.classify(category, includesPeers: !data.includePeers.peers.isEmpty, excludesRead: data.excludeRead, excludesMuted: data.excludeMuted)
}

public extension FolderIcon {
    convenience init(_ filter: ChatListFilter) {
        switch filter {
        case .allChats:
            self.init(emoticon: .allChats)
        case let .filter(_, _, custom, _):
            self.init(emoticon: FolderIconPolicy.emoticon(for: chatListFilterType(filter), custom: custom))
        }
    }
}
