import Foundation

extension EcoPreferences {
    static let integrationDefaults: [String: Any] = [
        "madIntegrations": false,
        "streaks": true,
        "streaksInChat": true,
        "streaksInProfile": true
    ]

    /// Accounts people linked to their Telegram profile in MadGram, read from MadGram's server. Off until the user turns
    /// it on, since it signs in to that server through its bot.
    public var madIntegrations: Bool {
        get { return self.bool("madIntegrations") }
        set { self.setOption(newValue, "madIntegrations") }
    }

    /// A private chat's streak, the days in a row both sides wrote, after the name in the chat list.
    public var streaks: Bool {
        get { return self.bool("streaks") }
        set { self.setOption(newValue, "streaks") }
    }

    /// The streak after the name in an open chat's title as well.
    public var streaksInChat: Bool {
        get { return self.bool("streaksInChat") }
        set { self.setOption(newValue, "streaksInChat") }
    }

    /// The streak after the name in a profile, which opens what it counts when tapped.
    public var streaksInProfile: Bool {
        get { return self.bool("streaksInProfile") }
        set { self.setOption(newValue, "streaksInProfile") }
    }
}
