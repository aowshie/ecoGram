import Foundation

extension EcoPreferences {
    static let storyDefaults: [String: Any] = [
        "hideStories": false
    ]

    public var hideStories: Bool {
        get { return self.bool("hideStories") }
        set { self.setOption(newValue, "hideStories") }
    }
}
