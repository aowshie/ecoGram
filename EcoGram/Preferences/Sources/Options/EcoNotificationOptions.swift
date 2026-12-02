import Foundation

extension EcoPreferences {
    static let sharedNotificationDefaults: [String: Any] = [
        "hideAccountInNotifications": false
    ]

    public var hideAccountInNotifications: Bool {
        get { return self.sharedBool("hideAccountInNotifications") }
        set { self.setSharedOption(newValue, "hideAccountInNotifications") }
    }
}
