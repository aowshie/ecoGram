import Foundation

extension EcoPreferences {
    static let chatListDefaults: [String: Any] = [
        "disableChatSwipeOptions": false,
        "disableDeleteChatSwipeOption": false
    ]

    public var disableChatSwipeOptions: Bool {
        get { return self.bool("disableChatSwipeOptions") }
        set { self.setOption(newValue, "disableChatSwipeOptions") }
    }

    public var disableDeleteChatSwipeOption: Bool {
        get { return self.bool("disableDeleteChatSwipeOption") }
        set { self.setOption(newValue, "disableDeleteChatSwipeOption") }
    }
}
