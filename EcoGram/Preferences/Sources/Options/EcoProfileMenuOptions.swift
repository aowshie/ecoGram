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

/// Whose More menu a setting is for: a user's profile, or a group's or channel's. The two menus offer different items,
/// so each has its own list, order and hidden set.
public enum EcoProfileMenuScope: String, CaseIterable {
    case user
    case chat

    /// The items this menu can show, in Telegram's own order, with ecoGram's Copy Link in the first group.
    public var actions: [EcoProfileMenuAction] {
        switch self {
        case .user:
            return [.changeWallpaper, .startSecretChat, .shareContact, .copyLink, .sendGift, .translate, .autoDelete, .sharing, .report, .clearMessages, .block]
        case .chat:
            return [.copyLink, .sendGift, .boost, .archivedStories, .statistics, .translate, .autoDelete, .report, .clearMessages, .leave]
        }
    }

    fileprivate var orderKey: String {
        switch self {
        case .user:
            return "profileMenuOrder"
        case .chat:
            return "channelMenuOrder"
        }
    }

    fileprivate var hiddenKey: String {
        switch self {
        case .user:
            return "profileMenuHidden"
        case .chat:
            return "channelMenuHidden"
        }
    }
}

/// Items of a profile's More menu that ecoGram lets the user hide and reorder (`EcoProfileMenuScope.actions` says which
/// menu has which).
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

    public func menuOrder(_ scope: EcoProfileMenuScope) -> [EcoProfileMenuAction] {
        return self.storedOrder(scope.orderKey, all: scope.actions).filter { scope.actions.contains($0) }
    }

    public func setMenuOrder(_ order: [EcoProfileMenuAction], _ scope: EcoProfileMenuScope) {
        self.setOption(order.map { $0.rawValue }, scope.orderKey)
    }

    public func isShown(_ action: EcoProfileMenuAction, _ scope: EcoProfileMenuScope) -> Bool {
        return !(self.defaults.stringArray(forKey: scope.hiddenKey) ?? []).contains(action.rawValue)
    }

    public func setShown(_ action: EcoProfileMenuAction, _ scope: EcoProfileMenuScope, _ value: Bool) {
        self.setOption(self.updatedHidden(scope.hiddenKey, action.rawValue, shown: value), scope.hiddenKey)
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
