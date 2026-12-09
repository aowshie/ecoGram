import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import AccountContext
import PresentationDataUtils
import TelegramStringFormatting
import SettingsUI
import AyuSettings
import AyuSettingsUI
import EcoBadges
import EcoPreferences
import EcoStrings
import EcoListUI

enum EcoSettingsAction: Hashable {
    case dataAndStorage
    case selectionPanel
    case contextMenu
    case profileMenu
    case channelMenu
    case feature(EcoFeatureCategory)
    case badges
    case spy
    case ayuCategory(AyuCategory)
    case protectedChats
}

private enum EcoSettingsSection: Int32 {
    case notifications
    case storage
    case chat
    case interface
    case media
    case integrations
    case spy
}

private enum EcoToggle: String {
    case localNotifications
}

typealias EcoSettingsEntry = EcoListEntry<EcoSettingsAction>

func ecoSettingsChanges() -> Signal<Void, NoError> {
    return Signal { subscriber in
        let center = NotificationCenter.default
        let observers = [EcoPreferences.didChange, AyuSettings.didChange].map { name in
            return center.addObserver(forName: name, object: nil, queue: .main, using: { _ in
                subscriber.putNext(Void())
            })
        }
        return ActionDisposable {
            for observer in observers {
                center.removeObserver(observer)
            }
        }
    }
}

private func ecoSettingsEntries(strings: EcoStrings, presentationStrings: PresentationStrings, theme: PresentationTheme, keptSize: String?, environment: EcoFeatureEnvironment) -> [EcoSettingsEntry] {
    let preferences = EcoPreferences.shared
    let iconColor = theme.list.itemAccentColor
    let featureStrings = EcoSettingsStrings(languageCode: strings.languageCode)
    let featureSections: (EcoFeatureCategory) -> [EcoFeatureSection] = { category in
        return ecoFeatureSections(category, strings: featureStrings, legacyStrings: strings, environment: environment)
    }
    var entries: [EcoSettingsEntry] = []
    var order = 0
    func next() -> Int {
        order += 1
        return order
    }

    // The section only holds the sideload keep-alive toggle; store builds have no section at all.
    if EcoPreferences.backgroundNotificationsAvailable {
        let notifications = EcoSettingsSection.notifications.rawValue
        entries.append(.header(section: notifications, order: next(), text: strings.get(.notificationsHeader)))
        entries.append(.toggle(section: notifications, order: next(), key: EcoToggle.localNotifications.rawValue, title: strings.get(.notificationsBackground), value: preferences.backgroundNotifications, enabled: true))
        entries.append(.notice(section: notifications, order: next(), text: strings.get(.notificationsFooter)))
    }

    let storage = EcoSettingsSection.storage.rawValue
    entries.append(.header(section: storage, order: next(), text: strings.get(.storageHeader)))
    entries.append(.category(section: storage, order: next(), action: .dataAndStorage, icon: ecoOutlineIcon("Item List/Icons/Data", color: iconColor), title: presentationStrings.ChatSettings_Title, subtitle: keptSize.flatMap { "\(strings.get(.usageTitle)): \($0)" } ?? strings.get(.usageTitle), label: ""))

    let chat = EcoSettingsSection.chat.rawValue
    let selectionEnabled = preferences.enabledSelectionActions.count
    let selectionTotal = EcoSelectionAction.allCases.count
    let contextEnabled = EcoContextAction.allCases.filter { preferences.isEnabled($0) }.count
    let contextTotal = EcoContextAction.allCases.count
    entries.append(.header(section: chat, order: next(), text: strings.get(.chatHeader)))
    entries.append(.category(section: chat, order: next(), action: .selectionPanel, icon: ecoOutlineIcon("Chat/Context Menu/Select", color: iconColor), title: strings.get(.selectionPanel), subtitle: ecoCountLabel(strings, enabled: selectionEnabled, total: selectionTotal), label: ecoStateLabel(presentationStrings, enabled: selectionEnabled, total: selectionTotal)))
    entries.append(.category(section: chat, order: next(), action: .contextMenu, icon: ecoOutlineIcon("Chat/Context Menu/More", color: iconColor), title: strings.get(.contextMenu), subtitle: ecoCountLabel(strings, enabled: contextEnabled, total: contextTotal), label: ecoStateLabel(presentationStrings, enabled: contextEnabled, total: contextTotal)))
    let profileMenuCounts = ecoProfileMenuCounts(.user)
    let channelMenuCounts = ecoProfileMenuCounts(.chat)
    entries.append(.category(section: chat, order: next(), action: .profileMenu, icon: ecoOutlineIcon("Chat/Context Menu/User", color: iconColor), title: strings.get(.profileMenu), subtitle: ecoCountLabel(strings, enabled: profileMenuCounts.enabled, total: profileMenuCounts.total), label: ecoStateLabel(presentationStrings, enabled: profileMenuCounts.enabled, total: profileMenuCounts.total)))
    entries.append(.category(section: chat, order: next(), action: .channelMenu, icon: ecoOutlineIcon("Chat/Context Menu/Channels", color: iconColor), title: strings.get(.channelMenu), subtitle: ecoCountLabel(strings, enabled: channelMenuCounts.enabled, total: channelMenuCounts.total), label: ecoStateLabel(presentationStrings, enabled: channelMenuCounts.enabled, total: channelMenuCounts.total)))
    entries.append(ecoFeatureCategoryEntry(.messages, section: chat, order: next(), featureStrings: featureStrings, presentationStrings: presentationStrings, iconColor: iconColor, sections: featureSections(.messages)))
    entries.append(.notice(section: chat, order: next(), text: strings.get(.chatFooter)))

    let interface = EcoSettingsSection.interface.rawValue
    let badgesEnabled = EcoBadgeSource.allCases.filter(ecoBadgeSourceEnabled).count
    let badgesTotal = EcoBadgeSource.allCases.count
    let badgesIcon = ecoCategoryIcon(key: "ecogram.badge.developer", color: iconColor, image: { EcoBadgeImages.image(.developer, side: 24.0) })
    entries.append(.header(section: interface, order: next(), text: featureStrings.get(.interfaceHeader)))
    for category in EcoFeatureCategory.interface {
        // Tabs counts its tabs that can be hidden as well as its switches.
        let extra = category == .tabs ? ecoOptionalTabCounts(environment: environment) : (enabled: 0, total: 0)
        entries.append(ecoFeatureCategoryEntry(category, section: interface, order: next(), featureStrings: featureStrings, presentationStrings: presentationStrings, iconColor: iconColor, sections: featureSections(category), extra: extra))
    }
    entries.append(.category(section: interface, order: next(), action: .badges, icon: badgesIcon, title: strings.get(.badgesTitle), subtitle: ecoCountLabel(strings, enabled: badgesEnabled, total: badgesTotal), label: ecoStateLabel(presentationStrings, enabled: badgesEnabled, total: badgesTotal)))

    let media = EcoSettingsSection.media.rawValue
    entries.append(.header(section: media, order: next(), text: featureStrings.get(.mediaHeader)))
    for category in EcoFeatureCategory.media + [.other] {
        entries.append(ecoFeatureCategoryEntry(category, section: media, order: next(), featureStrings: featureStrings, presentationStrings: presentationStrings, iconColor: iconColor, sections: featureSections(category)))
    }

    let integrations = EcoSettingsSection.integrations.rawValue
    entries.append(.header(section: integrations, order: next(), text: featureStrings.get(.integrationsHeader)))
    entries.append(ecoFeatureCategoryEntry(.integrations, section: integrations, order: next(), featureStrings: featureStrings, presentationStrings: presentationStrings, iconColor: iconColor, sections: featureSections(.integrations)))

    let spy = EcoSettingsSection.spy.rawValue
    let spyCounts = ecoSpyCounts(strings: strings, presentationStrings: presentationStrings, theme: theme)
    entries.append(.header(section: spy, order: next(), text: strings.get(.spyEssentials)))
    entries.append(.category(section: spy, order: next(), action: .spy, icon: ecoOutlineIcon("Chat/Context Menu/Eye", color: iconColor), title: strings.get(.spyTitle), subtitle: ecoCountLabel(strings, enabled: spyCounts.enabled, total: spyCounts.total), label: ecoStateLabel(presentationStrings, enabled: spyCounts.enabled, total: spyCounts.total)))
    if let version = ecoVersionText() {
        entries.append(.notice(section: spy, order: next(), text: version))
    }

    return entries
}

private func ecoVersionText() -> String? {
    let info = Bundle.main.infoDictionary
    guard let build = (info?["CFBundleVersion"] as? String).flatMap({ Int($0) }), let telegram = info?["CFBundleShortVersionString"] as? String else {
        return nil
    }
    // App Store builds carry the build number App Store Connect shows; sideload builds encode the CI run.
    if EcoPreferences.isStoreDistribution {
        return "ecoGram \(telegram) (\(build))"
    }
    guard build > 100_000 else {
        return nil
    }
    let attempt = build % 10
    let run = (build - 100_000) / 10
    return "ecoGram \(telegram) (\(run)" + (attempt > 1 ? ".\(attempt)" : "") + ")"
}

private func ecoFeatureCategoryEntry(_ category: EcoFeatureCategory, section: Int32, order: Int, featureStrings: EcoSettingsStrings, presentationStrings: PresentationStrings, iconColor: UIColor, sections: [EcoFeatureSection], extra: (enabled: Int, total: Int) = (0, 0)) -> EcoSettingsEntry {
    let toggleCounts = ecoFeatureCounts(sections)
    let counts = (enabled: toggleCounts.enabled + extra.enabled, total: toggleCounts.total + extra.total)
    if counts.total == 0 {
        return .category(section: section, order: order, action: .feature(category), icon: ecoOutlineIcon(category.icon, color: iconColor), title: category.title(featureStrings), subtitle: ecoFeatureChoiceSummary(sections) ?? "", label: "")
    }
    return .category(section: section, order: order, action: .feature(category), icon: ecoOutlineIcon(category.icon, color: iconColor), title: category.title(featureStrings), subtitle: ecoCountLabel(EcoStrings(languageCode: featureStrings.languageCode), enabled: counts.enabled, total: counts.total), label: ecoStateLabel(presentationStrings, enabled: counts.enabled, total: counts.total))
}

private func ecoApplyToggle(_ key: String, _ value: Bool) {
    let preferences = EcoPreferences.shared
    switch EcoToggle(rawValue: key) {
    case .localNotifications:
        preferences.backgroundNotifications = value
    case .none:
        break
    }
}

public func ecoSettingsController(context: AccountContext) -> ViewController {
    var pushControllerImpl: ((ViewController) -> Void)?
    var restartNoticeImpl: (() -> Void)?
    let searchQuery = ValuePromise<String?>(nil, ignoreRepeated: true)
    let searchToggles = Atomic<[String: EcoFeatureToggle]>(value: [:])

    let arguments = EcoListArguments<EcoSettingsAction>(context: context, toggle: { key, value in
        guard let toggle = searchToggles.with({ $0[key] }) else {
            ecoApplyToggle(key, value)
            return
        }
        toggle.apply(value)
        if toggle.requiresRestart {
            restartNoticeImpl?()
        }
    }, perform: { action in
        switch action {
        case .dataAndStorage:
            pushControllerImpl?(dataAndStorageController(context: context))
        case .selectionPanel:
            pushControllerImpl?(ecoSelectionPanelController(context: context))
        case .contextMenu:
            pushControllerImpl?(ecoContextMenuController(context: context))
        case .profileMenu:
            pushControllerImpl?(ecoProfileMenuController(context: context, scope: .user))
        case .channelMenu:
            pushControllerImpl?(ecoProfileMenuController(context: context, scope: .chat))
        case .feature(.tabs):
            pushControllerImpl?(ecoTabsController(context: context))
        case let .feature(category):
            pushControllerImpl?(ecoFeatureController(category, context: context))
        case .badges:
            pushControllerImpl?(ecoBadgesController(context: context))
        case .spy:
            pushControllerImpl?(ecoSpyController(context: context))
        case let .ayuCategory(category):
            pushControllerImpl?(ayuCategoryController(category, context: context))
        case .protectedChats:
            pushControllerImpl?(ecoProtectedChatsController(context: context))
        }
    })

    let keptStorage: Signal<Int64?, NoError> = .single(nil) |> then(context.engine.messages.ayuKeptTotalUpdates() |> map(Optional.init))
    let signal = combineLatest(Signal<Void, NoError>.single(Void()) |> then(ecoSettingsChanges()), context.sharedContext.presentationData, keptStorage, ecoFeatureEnvironment(context: context), searchQuery.get())
    |> map { _, presentationData, keptStorage, environment, query -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let strings = EcoStrings(languageCode: presentationData.strings.baseLanguageCode)
        let featureStrings = EcoSettingsStrings(languageCode: strings.languageCode)

        var rightNavigationButton: ItemListNavigationButton?
        var searchItem: ItemListControllerSearch?
        if query == nil {
            rightNavigationButton = ItemListNavigationButton(content: .icon(.search), style: .regular, enabled: true, action: {
                searchQuery.set("")
            })
        } else {
            searchItem = EcoSettingsSearchItem(theme: presentationData.theme, strings: presentationData.strings, cancel: {
                searchQuery.set(nil)
            }, queryUpdated: { value in
                searchQuery.set(value)
            })
        }

        let entries: [EcoSettingsEntry]
        if let query = query?.trimmingCharacters(in: .whitespacesAndNewlines), !query.isEmpty {
            let results = ecoSettingsSearchResults(query: query, strings: strings, presentationStrings: presentationData.strings, theme: presentationData.theme, featureSections: { category in
                return ecoFeatureSections(category, strings: featureStrings, legacyStrings: strings, environment: environment)
            })
            let _ = searchToggles.swap(results.toggles)
            entries = results.entries
        } else {
            let _ = searchToggles.swap([:])
            let keptSize = keptStorage.flatMap { dataSizeString($0, compact: true, formatting: DataSizeStringFormatting(presentationData: presentationData)) }
            entries = ecoSettingsEntries(strings: strings, presentationStrings: presentationData.strings, theme: presentationData.theme, keptSize: keptSize, environment: environment)
        }

        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(strings.get(.settingsTitle)), leftNavigationButton: nil, rightNavigationButton: rightNavigationButton, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, ensureVisibleItemTag: nil, searchItem: searchItem, initialScrollToItem: nil)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] c in
        (controller?.navigationController as? NavigationController)?.pushViewController(c)
    }
    restartNoticeImpl = { [weak controller] in
        if let controller {
            ecoPresentRestartNotice(context: context, in: controller)
        }
    }
    return controller
}
