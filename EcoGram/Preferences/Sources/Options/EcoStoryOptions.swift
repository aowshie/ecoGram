import Foundation

extension EcoPreferences {
    static let storyDefaults: [String: Any] = [
        "hideStories": false,
        "warnOnStoriesOpen": false,
        "storyStealthMode": false,
        "disableSwipeToRecordStory": false
    ]

    static let sharedStoryDefaults: [String: Any] = [
        "showRepostToStoryV2": true
    ]

    public var hideStories: Bool {
        get { return self.bool("hideStories") }
        set { self.setOption(newValue, "hideStories") }
    }

    public var warnOnStoriesOpen: Bool {
        get { return self.bool("warnOnStoriesOpen") }
        set { self.setOption(newValue, "warnOnStoriesOpen") }
    }

    public var storyStealthMode: Bool {
        get { return self.bool("storyStealthMode") }
        set { self.setOption(newValue, "storyStealthMode") }
    }

    public var disableSwipeToRecordStory: Bool {
        get { return self.bool("disableSwipeToRecordStory") }
        set { self.setOption(newValue, "disableSwipeToRecordStory") }
    }

    public var showRepostToStory: Bool {
        get { return self.sharedBool("showRepostToStoryV2") }
        set { self.setSharedOption(newValue, "showRepostToStoryV2") }
    }
}
