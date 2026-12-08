import Foundation

/// A profile header's buttons that ecoGram lets the user hide and reorder. A hidden one moves into the More menu, so
/// nothing a profile offers is lost. More itself is always shown.
public enum EcoProfileButton: String, CaseIterable {
    case message
    case call
    case videoCall
    case mute
    case search
}

/// Items of a profile's More menu, in Telegram's own order, with ecoGram's Copy Link after Share Contact.
public enum EcoProfileMenuAction: String, CaseIterable {
    case changeWallpaper
    case startSecretChat
    case shareContact
    case copyLink
    case sendGift
    case translate
    case boost
    case archivedStories
    case statistics
    case autoDelete
    case sharing
    case report
    case clearMessages
    case block
    case leave
}

extension EcoPreferences {
    public var profileButtonOrder: [EcoProfileButton] {
        return self.storedOrder("profileButtonOrder", all: EcoProfileButton.allCases)
    }

    public func setProfileButtonOrder(_ order: [EcoProfileButton]) {
        self.setOption(order.map { $0.rawValue }, "profileButtonOrder")
    }

    public func isShown(_ button: EcoProfileButton) -> Bool {
        return !(self.defaults.stringArray(forKey: "profileButtonHidden") ?? []).contains(button.rawValue)
    }

    public func setShown(_ button: EcoProfileButton, _ value: Bool) {
        self.setOption(self.updatedHidden("profileButtonHidden", button.rawValue, shown: value), "profileButtonHidden")
    }

    public var profileMenuOrder: [EcoProfileMenuAction] {
        return self.storedOrder("profileMenuOrder", all: EcoProfileMenuAction.allCases)
    }

    public func setProfileMenuOrder(_ order: [EcoProfileMenuAction]) {
        self.setOption(order.map { $0.rawValue }, "profileMenuOrder")
    }

    public func isShown(_ action: EcoProfileMenuAction) -> Bool {
        return !(self.defaults.stringArray(forKey: "profileMenuHidden") ?? []).contains(action.rawValue)
    }

    public func setShown(_ action: EcoProfileMenuAction, _ value: Bool) {
        self.setOption(self.updatedHidden("profileMenuHidden", action.rawValue, shown: value), "profileMenuHidden")
    }

    private func storedOrder<T: RawRepresentable & Equatable>(_ key: String, all: [T]) -> [T] where T.RawValue == String {
        let stored = (self.defaults.stringArray(forKey: key) ?? []).compactMap(T.init(rawValue:))
        var result: [T] = []
        for item in stored + all where !result.contains(item) {
            result.append(item)
        }
        return result
    }

    private func updatedHidden(_ key: String, _ value: String, shown: Bool) -> [String] {
        var hidden = Set(self.defaults.stringArray(forKey: key) ?? [])
        if shown {
            hidden.remove(value)
        } else {
            hidden.insert(value)
        }
        return hidden.sorted()
    }
}
