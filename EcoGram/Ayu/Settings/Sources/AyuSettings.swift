import Foundation

public final class AyuSettings {
    public static let shared = AyuSettings()
    public static let didChange = Notification.Name("ecogram.ayu.settingsDidChange")

    public static let mediaLimitOptions: [Int] = [0, 20, 100, 500, 1024]
    public static let cleanupOptions: [Int] = [0, 365, 180, 90, 30, 14, 7, 3, 1]

    private enum Key: String {
        case saveDeletedMessages
        case saveEditedMessages
        case saveGroupEdits
        case groupEditExceptions
        case saveChannelEdits
        case saveInBots
        case saveSelfDestructing
        case historyMediaLimitMegabytes
        case historyCleanupDays
        case clearHistoryOnLaunch
        case showAyuBadges

        var name: String {
            return "ecogram.ayu." + self.rawValue
        }
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.defaults.register(defaults: [
            Key.saveDeletedMessages.name: true,
            Key.saveEditedMessages.name: true,
            Key.saveGroupEdits.name: true,
            Key.saveChannelEdits.name: false,
            Key.saveInBots.name: false,
            Key.saveSelfDestructing.name: true,
            Key.historyMediaLimitMegabytes.name: 20,
            Key.historyCleanupDays.name: 0,
            Key.clearHistoryOnLaunch.name: false,
            Key.showAyuBadges.name: true
        ])
        self.migrateMediaLimit()
    }

    private func migrateMediaLimit() {
        let stored = self.defaults.integer(forKey: Key.historyMediaLimitMegabytes.name)
        guard !AyuSettings.mediaLimitOptions.contains(stored) else {
            return
        }
        let value = AyuSettings.mediaLimitOptions.first(where: { $0 >= stored }) ?? AyuSettings.mediaLimitOptions[AyuSettings.mediaLimitOptions.count - 1]
        self.defaults.set(value, forKey: Key.historyMediaLimitMegabytes.name)
    }

    public var saveDeletedMessages: Bool {
        get { return self.bool(.saveDeletedMessages) }
        set { self.set(newValue, .saveDeletedMessages) }
    }

    public var saveEditedMessages: Bool {
        get { return self.bool(.saveEditedMessages) }
        set { self.set(newValue, .saveEditedMessages) }
    }

    public var saveGroupEdits: Bool {
        get { return self.bool(.saveGroupEdits) }
        set { self.set(newValue, .saveGroupEdits) }
    }

    /// The groups with a setting of their own, by peer id.
    public var groupEditExceptions: [Int64: Bool] {
        get {
            let stored = self.defaults.dictionary(forKey: Key.groupEditExceptions.name) as? [String: Bool] ?? [:]
            return Dictionary(uniqueKeysWithValues: stored.compactMap { key, value in Int64(key).map { ($0, value) } })
        }
        set {
            self.set(Dictionary(uniqueKeysWithValues: newValue.map { (String($0.key), $0.value) }), .groupEditExceptions)
        }
    }

    public func savesEdits(inGroup peerId: Int64) -> Bool {
        return self.groupEditExceptions[peerId] ?? self.saveGroupEdits
    }

    public var saveChannelEdits: Bool {
        get { return self.bool(.saveChannelEdits) }
        set { self.set(newValue, .saveChannelEdits) }
    }

    public var saveInBots: Bool {
        get { return self.bool(.saveInBots) }
        set { self.set(newValue, .saveInBots) }
    }

    public var saveSelfDestructing: Bool {
        get { return self.bool(.saveSelfDestructing) }
        set { self.set(newValue, .saveSelfDestructing) }
    }

    public var keepsSelfDestructingMedia: Bool {
        return self.saveDeletedMessages && self.saveSelfDestructing
    }

    public var historyMediaLimitMegabytes: Int {
        get { return self.defaults.integer(forKey: Key.historyMediaLimitMegabytes.name) }
        set { self.set(newValue, .historyMediaLimitMegabytes) }
    }

    public var historyCleanupDays: Int {
        get { return self.defaults.integer(forKey: Key.historyCleanupDays.name) }
        set { self.set(newValue, .historyCleanupDays) }
    }

    public var clearHistoryOnLaunch: Bool {
        get { return self.bool(.clearHistoryOnLaunch) }
        set { self.set(newValue, .clearHistoryOnLaunch) }
    }

    public var showAyuBadges: Bool {
        get { return self.bool(.showAyuBadges) }
        set { self.set(newValue, .showAyuBadges) }
    }

    public var historyMediaLimitBytes: Int64 {
        return Int64(self.historyMediaLimitMegabytes) * 1024 * 1024
    }

    private func bool(_ key: Key) -> Bool {
        return self.defaults.bool(forKey: key.name)
    }

    private func set(_ value: Any, _ key: Key) {
        self.defaults.set(value, forKey: key.name)
        NotificationCenter.default.post(name: AyuSettings.didChange, object: self)
    }
}
