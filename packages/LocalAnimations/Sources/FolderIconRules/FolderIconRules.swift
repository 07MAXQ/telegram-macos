public enum FolderEmoticon: Equatable {
    case emoji(String)
    case allChats
    case groups
    case read
    case personal
    case unmuted
    case unread
    case channels
    case bots
    case folder

    public var emoji: String? {
        switch self {
        case let .emoji(emoji):
            return emoji
        case .allChats: return "💬"
        case .personal: return "👤"
        case .groups: return "👥"
        case .read: return "✅"
        case .unmuted: return "🔔"
        case .unread: return "☑️"
        case .channels: return "📢"
        case .bots: return "🤖"
        case .folder: return "🗂"
        }
    }

    public var iconName: String {
        switch self {
        case .personal, .emoji("👤"): return "Icon_Sidebar_Personal"
        case .groups, .emoji("👥"): return "Icon_Sidebar_Group"
        case .channels, .emoji("📢"): return "Icon_Sidebar_Channel"
        case .allChats, .emoji("💬"): return "Icon_Sidebar_AllChats"
        case .read, .emoji("✅"): return "Icon_Sidebar_Read"
        case .unread, .emoji("☑️"): return "Icon_Sidebar_Unread"
        case .unmuted, .emoji("🔔"): return "Icon_Sidebar_Unmuted"
        case .bots, .emoji("🤖"): return "Icon_Sidebar_Bot"
        case .emoji("🐶"), .emoji("🐱"): return "Icon_Sidebar_Animal"
        case .emoji("📕"): return "Icon_Sidebar_Book"
        case .emoji("💰"): return "Icon_Sidebar_Coin"
        case .emoji("📸"): return "Icon_Sidebar_Flash"
        case .emoji("🎮"): return "Icon_Sidebar_Game"
        case .emoji("🏡"): return "Icon_Sidebar_Home"
        case .emoji("💡"): return "Icon_Sidebar_Lamp"
        case .emoji("👍"): return "Icon_Sidebar_Like"
        case .emoji("🔒"): return "Icon_Sidebar_Lock"
        case .emoji("❤️"): return "Icon_Sidebar_Love"
        case .emoji("➕"): return "Icon_Sidebar_Math"
        case .emoji("🎵"): return "Icon_Sidebar_Music"
        case .emoji("🎨"): return "Icon_Sidebar_Paint"
        case .emoji("✈️"): return "Icon_Sidebar_Plane"
        case .emoji("⚽️"): return "Icon_Sidebar_Sport"
        case .emoji("⭐"): return "Icon_Sidebar_Star"
        case .emoji("🎓"): return "Icon_Sidebar_Student"
        case .emoji("🛫"): return "Icon_Sidebar_Telegram"
        case .emoji("👨‍💼"): return "Icon_Sidebar_Work"
        case .emoji("🍷"): return "Icon_Sidebar_Wine"
        case .emoji("🎭"): return "Icon_Sidebar_Mask"
        case .folder, .emoji: return "Icon_Sidebar_Folder"
        }
    }
}

public enum ChatListFilterType {
    case generic
    case unmuted
    case unread
    case channels
    case groups
    case bots
    case contacts
    case nonContacts
}

public enum FolderIconPolicy {
    public enum Category {
        case all, channels, groups, bots, contacts, nonContacts, other
    }

    public static func classify(_ category: Category, includesPeers: Bool, excludesRead: Bool, excludesMuted: Bool) -> ChatListFilterType {
        guard !includesPeers else { return .generic }
        switch category {
        case .all:
            if excludesRead { return .unread }
            if excludesMuted { return .unmuted }
            return .generic
        case .channels: return .channels
        case .groups: return .groups
        case .bots: return .bots
        case .contacts: return .contacts
        case .nonContacts: return .nonContacts
        case .other: return .generic
        }
    }

    public static func emoticon(for type: ChatListFilterType, custom: String?) -> FolderEmoticon {
        if let custom { return .emoji(custom) }
        switch type {
        case .bots: return .bots
        case .channels: return .channels
        case .contacts, .nonContacts: return .personal
        case .groups: return .groups
        case .unmuted: return .unmuted
        case .unread: return .unread
        case .generic: return .folder
        }
    }
}
