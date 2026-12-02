import Foundation

public enum EcoDoubleTapAction: String, CaseIterable {
    case `default`
    case none
    case edit
}

extension EcoPreferences {
    static let messageDefaults: [String: Any] = [
        "secondsInMessages": false,
        "messageDoubleTapActionOutgoing": EcoDoubleTapAction.default.rawValue,
        "wideChannelPosts": false,
        "hideReactions": false,
        "disableSnapDeletionEffect": false,
        "disableSendAsButton": false,
        "hideRecordingButton": false,
        "sendWithReturnKey": false,
        "hideChannelBottomButton": false,
        "disableScrollToNextChannel": false,
        "disableScrollToNextTopic": false
    ]

    public var secondsInMessages: Bool {
        get { return self.bool("secondsInMessages") }
        set { self.setOption(newValue, "secondsInMessages") }
    }

    public var outgoingDoubleTapAction: EcoDoubleTapAction {
        get { return self.choice("messageDoubleTapActionOutgoing", fallback: .default) }
        set { self.setOption(newValue.rawValue, "messageDoubleTapActionOutgoing") }
    }

    public var wideChannelPosts: Bool {
        get { return self.bool("wideChannelPosts") }
        set { self.setOption(newValue, "wideChannelPosts") }
    }

    public var compactReactions: Bool {
        get { return self.bool("hideReactions") }
        set { self.setOption(newValue, "hideReactions") }
    }

    public var disableDeletionEffect: Bool {
        get { return self.bool("disableSnapDeletionEffect") }
        set { self.setOption(newValue, "disableSnapDeletionEffect") }
    }

    public var disableSendAsButton: Bool {
        get { return self.bool("disableSendAsButton") }
        set { self.setOption(newValue, "disableSendAsButton") }
    }

    public var hideRecordingButton: Bool {
        get { return self.bool("hideRecordingButton") }
        set { self.setOption(newValue, "hideRecordingButton") }
    }

    public var sendWithReturnKey: Bool {
        get { return self.bool("sendWithReturnKey") }
        set { self.setOption(newValue, "sendWithReturnKey") }
    }

    public var hideChannelBottomButton: Bool {
        get { return self.bool("hideChannelBottomButton") }
        set { self.setOption(newValue, "hideChannelBottomButton") }
    }

    public var disableScrollToNextChannel: Bool {
        get { return self.bool("disableScrollToNextChannel") }
        set { self.setOption(newValue, "disableScrollToNextChannel") }
    }

    public var disableScrollToNextTopic: Bool {
        get { return self.bool("disableScrollToNextTopic") }
        set { self.setOption(newValue, "disableScrollToNextTopic") }
    }
}
