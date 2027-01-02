import Foundation

extension EcoPreferences {
    static let sharedAppearanceDefaults: [String: Any] = [
        "disableLiquidGlass": false
    ]

    /// Shared with the extensions, so the share sheet looks like the app.
    public var disableLiquidGlass: Bool {
        get { return self.sharedBool("disableLiquidGlass") }
        set { self.setSharedOption(newValue, "disableLiquidGlass") }
    }
}
