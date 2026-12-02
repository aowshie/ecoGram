import Foundation

public enum EcoChatListLines: String, CaseIterable {
    case three = "3"
    case two = "2"
    case one = "1"
}

extension EcoPreferences {
    static let chatListDefaults: [String: Any] = [
        "compactChatList": false,
        "chatListLines": EcoChatListLines.three.rawValue,
        "disableChatSwipeOptions": false,
        "disableDeleteChatSwipeOption": false
    ]

    public var compactChatList: Bool {
        get { return self.bool("compactChatList") }
        set { self.setOption(newValue, "compactChatList") }
    }

    public var chatListLines: EcoChatListLines {
        get { return self.choice("chatListLines", fallback: .three) }
        set { self.setOption(newValue.rawValue, "chatListLines") }
    }

    public var disableChatSwipeOptions: Bool {
        get { return self.bool("disableChatSwipeOptions") }
        set { self.setOption(newValue, "disableChatSwipeOptions") }
    }

    public var disableDeleteChatSwipeOption: Bool {
        get { return self.bool("disableDeleteChatSwipeOption") }
        set { self.setOption(newValue, "disableDeleteChatSwipeOption") }
    }
}
