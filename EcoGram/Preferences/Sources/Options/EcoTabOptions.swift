import Foundation

extension EcoPreferences {
    static let tabDefaults: [String: Any] = [
        "hideTabBar": false,
        "showTabNames": true,
        "wideTabBar": false,
        "tabBarSearchEnabled": true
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

    public var tabBarSearchEnabled: Bool {
        get { return self.bool("tabBarSearchEnabled") }
        set { self.setOption(newValue, "tabBarSearchEnabled") }
    }
}
