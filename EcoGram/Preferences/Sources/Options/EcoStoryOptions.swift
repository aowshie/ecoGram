import Foundation

extension EcoPreferences {
    static let storyDefaults: [String: Any] = [
        "hideStories": false,
        "storyStealthMode": false
    ]

    public var hideStories: Bool {
        get { return self.bool("hideStories") }
        set { self.setOption(newValue, "hideStories") }
    }

    public var storyStealthMode: Bool {
        get { return self.bool("storyStealthMode") }
        set { self.setOption(newValue, "storyStealthMode") }
    }
}
