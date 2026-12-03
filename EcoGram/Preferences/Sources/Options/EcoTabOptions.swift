import Foundation

public enum EcoRootTab: String, CaseIterable {
    case contacts
    case calls
    case news
    case chats
    case settings

    public var isAlwaysShown: Bool {
        switch self {
        case .chats, .settings:
            return true
        case .contacts, .calls, .news:
            return false
        }
    }
}

extension EcoPreferences {
    static let tabDefaults: [String: Any] = [
        "hideTabBar": false,
        "showTabNames": true,
        "wideTabBar": false,
        "tabOrder": EcoRootTab.allCases.map { $0.rawValue },
        "hiddenTabs": [String]()
    ]

    public var hideTabBar: Bool {
        get { return self.bool("hideTabBar") }
        set { self.setOption(newValue, "hideTabBar") }
    }

    public var showTabNames: Bool {
        get { return self.bool("showTabNames") }
        set { self.setOption(newValue, "showTabNames") }
    }

    public var wideTabBar: Bool {
        get { return self.bool("wideTabBar") }
        set { self.setOption(newValue, "wideTabBar") }
    }

    public var tabOrder: [EcoRootTab] {
        let stored = (self.defaults.stringArray(forKey: "tabOrder") ?? []).compactMap(EcoRootTab.init(rawValue:))
        var result: [EcoRootTab] = []
        for tab in stored + EcoRootTab.allCases where !result.contains(tab) {
            result.append(tab)
        }
        return result
    }

    public func setTabOrder(_ order: [EcoRootTab]) {
        self.setOption(order.map { $0.rawValue }, "tabOrder")
    }

    public func isTabShown(_ tab: EcoRootTab) -> Bool {
        if tab.isAlwaysShown {
            return true
        }
        return !(self.defaults.stringArray(forKey: "hiddenTabs") ?? []).contains(tab.rawValue)
    }

    public func setTabShown(_ tab: EcoRootTab, _ value: Bool) {
        guard !tab.isAlwaysShown else {
            return
        }
        var hidden = Set(self.defaults.stringArray(forKey: "hiddenTabs") ?? [])
        if value {
            hidden.remove(tab.rawValue)
        } else {
            hidden.insert(tab.rawValue)
        }
        self.setOption(hidden.sorted(), "hiddenTabs")
    }
}
