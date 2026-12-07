import Foundation

public final class EcoPreferences {
    public static let shared = EcoPreferences()
    public static let didChange = Notification.Name("ecogram.preferencesDidChange")

    private enum Key: String {
        case backgroundNotifications
        case hideProfileShortcuts
        case islandAvatarAnimation
        case selectionOrder
        case selectionEnabled
        case contextOrder
        case contextEnabled
        case badgeOrder
        case showEcoBadges
        case allowsProtectedScreenshots
        case allowsProtectedCopy
        case allowsProtectedSaving
        case forwardsProtectedAsShot
        case initialContextMenuApplied = "swiftgramDefaultsApplied.v2"
        case shotDefaultApplied
        case shotFromHereDefaultApplied

        var name: String {
            return "ecogram." + self.rawValue
        }
    }

    let defaults: UserDefaults
    let sharedDefaults: UserDefaults?
    private let badgeOrderLock = NSLock()
    private var cachedBadgeOrder: [EcoBadgeSource]?

    public init(defaults: UserDefaults = .standard, sharedDefaults: UserDefaults? = UserDefaults(suiteName: ecoAppGroupIdentifier())) {
        self.defaults = defaults
        self.sharedDefaults = sharedDefaults
        self.defaults.register(defaults: EcoPreferences.optionDefaults)
        self.sharedDefaults?.register(defaults: EcoPreferences.sharedOptionDefaults)
        self.defaults.register(defaults: [
            Key.backgroundNotifications.name: true,
            Key.hideProfileShortcuts.name: false,
            Key.islandAvatarAnimation.name: true,
            Key.showEcoBadges.name: true,
            Key.allowsProtectedScreenshots.name: false,
            Key.allowsProtectedCopy.name: false,
            Key.allowsProtectedSaving.name: false,
            Key.forwardsProtectedAsShot.name: false
        ])
        self.applyInitialContextMenu()
        self.applyContextDefaults()
    }

    // App Store and TestFlight builds carry no embedded provisioning profile. They get real push
    // notifications through APNs, and the silent-audio keep-alive behind local notifications is not
    // allowed there (App Store Review Guideline 2.5.4), so it is disconnected in those builds.
    public static let isStoreDistribution: Bool = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision") == nil

    public static var backgroundNotificationsAvailable: Bool {
        return !EcoPreferences.isStoreDistribution
    }

    public var backgroundNotifications: Bool {
        get { return EcoPreferences.backgroundNotificationsAvailable && self.defaults.bool(forKey: Key.backgroundNotifications.name) }
        set { self.store(newValue, .backgroundNotifications) }
    }

    public var hideProfileShortcuts: Bool {
        get { return self.defaults.bool(forKey: Key.hideProfileShortcuts.name) }
        set { self.store(newValue, .hideProfileShortcuts) }
    }

    public var islandAvatarAnimation: Bool {
        get { return self.defaults.bool(forKey: Key.islandAvatarAnimation.name) }
        set { self.store(newValue, .islandAvatarAnimation) }
    }

    public var allowsProtectedScreenshots: Bool {
        get { return self.defaults.bool(forKey: Key.allowsProtectedScreenshots.name) }
        set {
            if !newValue {
                self.defaults.set(false, forKey: Key.forwardsProtectedAsShot.name)
            }
            self.store(newValue, .allowsProtectedScreenshots)
        }
    }

    public var allowsProtectedCopy: Bool {
        get { return self.defaults.bool(forKey: Key.allowsProtectedCopy.name) }
        set { self.store(newValue, .allowsProtectedCopy) }
    }

    public var allowsProtectedSaving: Bool {
        get { return self.defaults.bool(forKey: Key.allowsProtectedSaving.name) }
        set { self.store(newValue, .allowsProtectedSaving) }
    }

    public var forwardsProtectedAsShot: Bool {
        get { return self.allowsProtectedScreenshots && self.defaults.bool(forKey: Key.forwardsProtectedAsShot.name) }
        set { self.store(newValue && self.allowsProtectedScreenshots, .forwardsProtectedAsShot) }
    }

    public var protectedChatOptions: [Bool] {
        return [self.allowsProtectedScreenshots, self.allowsProtectedCopy, self.allowsProtectedSaving, self.forwardsProtectedAsShot]
    }

    public var showEcoBadges: Bool {
        get { return self.defaults.bool(forKey: Key.showEcoBadges.name) }
        set { self.store(newValue, .showEcoBadges) }
    }

    public var badgeOrder: [EcoBadgeSource] {
        self.badgeOrderLock.lock()
        defer {
            self.badgeOrderLock.unlock()
        }
        if let cached = self.cachedBadgeOrder {
            return cached
        }
        let order: [EcoBadgeSource] = self.ordered(key: .badgeOrder, all: EcoBadgeSource.allCases)
        self.cachedBadgeOrder = order
        return order
    }

    public func setBadgeOrder(_ order: [EcoBadgeSource]) {
        self.badgeOrderLock.lock()
        self.defaults.set(order.map { $0.rawValue }, forKey: Key.badgeOrder.name)
        self.cachedBadgeOrder = nil
        self.badgeOrderLock.unlock()
        NotificationCenter.default.post(name: EcoPreferences.didChange, object: self)
    }

    public var selectionOrder: [EcoSelectionAction] {
        return self.ordered(key: .selectionOrder, all: EcoSelectionAction.allCases)
    }

    public var enabledSelectionActions: [EcoSelectionAction] {
        return Array(self.selectionOrder.filter { self.isEnabled($0) }.prefix(EcoSelectionAction.maximumEnabled))
    }

    public func isEnabled(_ action: EcoSelectionAction) -> Bool {
        return self.enabledSet(key: .selectionEnabled, defaults: EcoSelectionAction.enabledByDefault).contains(action)
    }

    @discardableResult
    public func setEnabled(_ action: EcoSelectionAction, _ value: Bool) -> Bool {
        var enabled = self.enabledSet(key: .selectionEnabled, defaults: EcoSelectionAction.enabledByDefault)
        if value {
            if !enabled.contains(action) && enabled.count >= EcoSelectionAction.maximumEnabled {
                return false
            }
            enabled.insert(action)
        } else {
            enabled.remove(action)
        }
        self.store(enabled.map { $0.rawValue }.sorted(), .selectionEnabled)
        return true
    }

    public func setSelectionOrder(_ order: [EcoSelectionAction]) {
        self.store(order.map { $0.rawValue }, .selectionOrder)
    }

    public var contextOrder: [EcoContextAction] {
        return self.ordered(key: .contextOrder, all: EcoContextAction.allCases)
    }

    public var enabledContextActions: [EcoContextAction] {
        return self.contextOrder.filter { self.isEnabled($0) }
    }

    public func isEnabled(_ action: EcoContextAction) -> Bool {
        if let key = action.optionKey {
            return self.defaults.bool(forKey: key)
        }
        return self.enabledSet(key: .contextEnabled, defaults: EcoContextAction.enabledByDefault).contains(action)
    }

    public func setEnabled(_ action: EcoContextAction, _ value: Bool) {
        if let key = action.optionKey {
            self.setOption(value, key)
            return
        }
        var enabled = self.enabledSet(key: .contextEnabled, defaults: EcoContextAction.enabledByDefault)
        if value {
            enabled.insert(action)
        } else {
            enabled.remove(action)
        }
        self.store(enabled.map { $0.rawValue }.sorted(), .contextEnabled)
    }

    public func setContextOrder(_ order: [EcoContextAction]) {
        self.store(order.map { $0.rawValue }, .contextOrder)
    }

    private func applyInitialContextMenu() {
        guard !self.defaults.bool(forKey: Key.initialContextMenuApplied.name) else {
            return
        }
        let values: [EcoContextAction: Bool] = [
            .report: false,
            .reply: true,
            .pin: true,
            .restrict: true,
            .selectFromAuthor: true
        ]
        for (action, value) in values {
            if let key = action.optionKey {
                self.defaults.set(value, forKey: key)
            }
        }
        self.defaults.set(true, forKey: Key.initialContextMenuApplied.name)
    }

    private func applyContextDefaults() {
        self.introduce(.shot, after: .forward, flag: .shotDefaultApplied)
        self.introduce(.shotFromHere, after: .shot, flag: .shotFromHereDefaultApplied)
    }

    private func introduce(_ action: EcoContextAction, after anchor: EcoContextAction, flag: Key) {
        guard !self.defaults.bool(forKey: flag.name) else {
            return
        }
        if var order = self.defaults.stringArray(forKey: Key.contextOrder.name) {
            order.removeAll(where: { $0 == action.rawValue })
            let index = order.firstIndex(of: anchor.rawValue).map { $0 + 1 } ?? 0
            order.insert(action.rawValue, at: index)
            self.defaults.set(order, forKey: Key.contextOrder.name)
        }
        if action.optionKey == nil, var enabled = self.defaults.stringArray(forKey: Key.contextEnabled.name), !enabled.contains(action.rawValue) {
            enabled.append(action.rawValue)
            self.defaults.set(enabled.sorted(), forKey: Key.contextEnabled.name)
        }
        self.defaults.set(true, forKey: flag.name)
    }

    private func ordered<T: RawRepresentable & CaseIterable & Equatable>(key: Key, all: T.AllCases) -> [T] where T.RawValue == String {
        let stored = (self.defaults.stringArray(forKey: key.name) ?? []).compactMap(T.init(rawValue:))
        var result: [T] = []
        for item in stored where !result.contains(item) {
            result.append(item)
        }
        for item in all where !result.contains(item) {
            result.append(item)
        }
        return result
    }

    private func enabledSet<T: RawRepresentable & Hashable>(key: Key, defaults: Set<T>) -> Set<T> where T.RawValue == String {
        guard let stored = self.defaults.stringArray(forKey: key.name) else {
            return defaults
        }
        return Set(stored.compactMap(T.init(rawValue:)))
    }

    private func store(_ value: Any, _ key: Key) {
        self.defaults.set(value, forKey: key.name)
        NotificationCenter.default.post(name: EcoPreferences.didChange, object: self)
    }
}
