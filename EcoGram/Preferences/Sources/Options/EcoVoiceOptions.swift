import Foundation

extension EcoPreferences {
    static let voiceDefaults: [String: Any] = [
        "forceBuiltInMic": false,
        "confirmCalls": true
    ]

    public var forceBuiltInMicrophone: Bool {
        get { return self.bool("forceBuiltInMic") }
        set { self.setOption(newValue, "forceBuiltInMic") }
    }

    public var confirmCalls: Bool {
        get { return self.bool("confirmCalls") }
        set { self.setOption(newValue, "confirmCalls") }
    }
}
