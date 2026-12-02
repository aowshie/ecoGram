import Foundation

public enum EcoDownloadBoost: String, CaseIterable {
    case none
    case medium
    case maximum
}

extension EcoPreferences {
    static let networkDefaults: [String: Any] = [
        "uploadSpeedBoost": false,
        "downloadSpeedBoost": EcoDownloadBoost.none.rawValue
    ]

    public var uploadSpeedBoost: Bool {
        get { return self.bool("uploadSpeedBoost") }
        set { self.setOption(newValue, "uploadSpeedBoost") }
    }

    public var downloadSpeedBoost: EcoDownloadBoost {
        get { return self.choice("downloadSpeedBoost", fallback: .none) }
        set { self.setOption(newValue.rawValue, "downloadSpeedBoost") }
    }
}
