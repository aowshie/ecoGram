import Foundation

public enum EcoIslandEffectStyle: String, CaseIterable {
    case ecogram
    case telegram
}

extension EcoPreferences {
    static let profileDefaults: [String: Any] = [
        "hidePhoneInSettings": true,
        "showProfileId": true,
        "showDC": false,
        "showCreationDate": true,
        "showRegDate": true,
        "accountColorsSaturation": 100,
        "islandEffectStyle": EcoIslandEffectStyle.ecogram.rawValue
    ]

    public var hidePhoneInSettings: Bool {
        get { return self.bool("hidePhoneInSettings") }
        set { self.setOption(newValue, "hidePhoneInSettings") }
    }

    public var showProfileId: Bool {
        get { return self.bool("showProfileId") }
        set { self.setOption(newValue, "showProfileId") }
    }

    public var showDataCenter: Bool {
        get { return self.bool("showDC") }
        set { self.setOption(newValue, "showDC") }
    }

    public var showCreationDate: Bool {
        get { return self.bool("showCreationDate") }
        set { self.setOption(newValue, "showCreationDate") }
    }

    public var showRegistrationDate: Bool {
        get { return self.bool("showRegDate") }
        set { self.setOption(newValue, "showRegDate") }
    }

    public var accountColorsSaturation: Int32 {
        get { return max(0, min(100, self.int32("accountColorsSaturation"))) }
        set { self.setOption(Int(max(0, min(100, newValue))), "accountColorsSaturation") }
    }

    public var islandEffectStyle: EcoIslandEffectStyle {
        get { return self.choice("islandEffectStyle", fallback: .ecogram) }
        set { self.setOption(newValue.rawValue, "islandEffectStyle") }
    }
}
