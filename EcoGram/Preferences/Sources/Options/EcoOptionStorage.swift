import Foundation

extension EcoPreferences {
    static let optionDefaults: [String: Any] = [
        EcoPreferences.profileDefaults,
        EcoPreferences.tabDefaults,
        EcoPreferences.folderDefaults,
        EcoPreferences.chatListDefaults,
        EcoPreferences.storyDefaults,
        EcoPreferences.messageDefaults,
        EcoPreferences.mediaDefaults,
        EcoPreferences.translationDefaults,
        EcoPreferences.voiceDefaults,
        EcoPreferences.networkDefaults,
        EcoPreferences.contextDefaults,
        EcoPreferences.integrationDefaults
    ].reduce(into: [:]) { result, values in
        result.merge(values, uniquingKeysWith: { current, _ in current })
    }

    static let sharedOptionDefaults: [String: Any] = [
        EcoPreferences.sharedMediaDefaults,
        EcoPreferences.sharedNotificationDefaults,
        EcoPreferences.sharedAppearanceDefaults
    ].reduce(into: [:]) { result, values in
        result.merge(values, uniquingKeysWith: { current, _ in current })
    }

    func bool(_ key: String) -> Bool {
        return self.defaults.bool(forKey: key)
    }

    func int32(_ key: String) -> Int32 {
        return Int32(clamping: self.defaults.integer(forKey: key))
    }

    func choice<T: RawRepresentable>(_ key: String, fallback: T) -> T where T.RawValue == String {
        return self.defaults.string(forKey: key).flatMap(T.init(rawValue:)) ?? fallback
    }

    func sharedBool(_ key: String) -> Bool {
        return (self.sharedDefaults ?? self.defaults).bool(forKey: key)
    }

    func setOption(_ value: Any, _ key: String) {
        self.defaults.set(value, forKey: key)
        NotificationCenter.default.post(name: EcoPreferences.didChange, object: self)
    }

    func setSharedOption(_ value: Any, _ key: String) {
        (self.sharedDefaults ?? self.defaults).set(value, forKey: key)
        NotificationCenter.default.post(name: EcoPreferences.didChange, object: self)
    }
}
