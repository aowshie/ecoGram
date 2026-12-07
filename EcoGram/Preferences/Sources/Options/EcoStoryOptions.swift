import Foundation

extension EcoPreferences {
    // Story stealth mode stops sending story views, like ghost mode, and is disconnected for the same reason:
    // Telegram's API Terms of Service. Set this to true to reconnect it.
    public static let storyStealthAvailable = false

    static let storyDefaults: [String: Any] = [
        "hideStories": false,
        "storyStealthMode": false
    ]

    public var hideStories: Bool {
        get { return self.bool("hideStories") }
        set { self.setOption(newValue, "hideStories") }
    }

    public var storyStealthMode: Bool {
        get { return EcoPreferences.storyStealthAvailable && self.bool("storyStealthMode") }
        set { self.setOption(newValue, "storyStealthMode") }
    }
}
