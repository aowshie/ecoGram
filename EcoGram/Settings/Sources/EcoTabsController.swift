import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import AccountContext
import AppBundle
import NewsFeedSupport
import EcoPreferences
import EcoStrings

private final class EcoTabsArguments {
    let toggleTab: (EcoRootTab) -> Void
    let toggleOption: (String, Bool) -> Void

    init(toggleTab: @escaping (EcoRootTab) -> Void, toggleOption: @escaping (String, Bool) -> Void) {
        self.toggleTab = toggleTab
        self.toggleOption = toggleOption
    }
}

private struct EcoTabRow: Equatable {
    let tab: EcoRootTab
    let title: String
    let isShown: Bool
}

private enum EcoTabsEntry: ItemListNodeEntry {
    case header(text: String)
    case tab(index: Int, row: EcoTabRow)
    case tabsFooter(text: String)
    case option(section: Int32, index: Int, id: String, title: String, value: Bool)
    case optionFooter(section: Int32, text: String)

    var section: ItemListSectionId {
        switch self {
        case .header, .tab, .tabsFooter:
            return 0
        case let .option(section, _, _, _, _), let .optionFooter(section, _):
            return section
        }
    }

    var stableId: String {
        switch self {
        case .header:
            return "header"
        case let .tab(_, row):
            return "tab." + row.tab.rawValue
        case .tabsFooter:
            return "tabsFooter"
        case let .option(_, _, id, _, _):
            return "option." + id
        case let .optionFooter(section, _):
            return "optionFooter.\(section)"
        }
    }

    private var sortIndex: (Int32, Int) {
        switch self {
        case .header:
            return (0, 0)
        case let .tab(index, _):
            return (0, index + 1)
        case .tabsFooter:
            return (0, Int.max)
        case let .option(section, index, _, _, _):
            return (section, index)
        case let .optionFooter(section, _):
            return (section, Int.max)
        }
    }

    static func <(lhs: EcoTabsEntry, rhs: EcoTabsEntry) -> Bool {
        return lhs.sortIndex < rhs.sortIndex
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! EcoTabsArguments
        switch self {
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .tab(_, row):
            return EcoReorderItem(presentationData: presentationData, title: row.title, icon: ecoRootTabIcon(row.tab), isChecked: row.isShown, sectionId: self.section, toggle: {
                arguments.toggleTab(row.tab)
            })
        case let .tabsFooter(text), let .optionFooter(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .option(_, _, id, title, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, maximumNumberOfLines: 0, sectionId: self.section, style: .blocks, updated: { value in
                arguments.toggleOption(id, value)
            })
        }
    }
}

private func ecoRootTabIcon(_ tab: EcoRootTab) -> UIImage? {
    let name: String
    switch tab {
    case .contacts:
        name = "IconContacts"
    case .calls:
        name = "IconCalls"
    case .news:
        name = "IconNews"
    case .chats:
        name = "IconChats"
    case .settings:
        name = "IconSettings"
    }
    return UIImage(bundleImageName: "Chat List/Tabs/" + name)
}

private func ecoRootTabTitle(_ tab: EcoRootTab, strings: PresentationStrings) -> String {
    switch tab {
    case .contacts:
        return strings.Contacts_Title
    case .calls:
        return strings.Calls_TabTitle
    case .news:
        return strings.News_Title
    case .chats:
        return strings.DialogList_Title
    case .settings:
        return strings.Settings_Title
    }
}

private func ecoCallsTabShown(context: AccountContext) -> Signal<Bool, NoError> {
    return context.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.callListSettings])
    |> map { sharedData -> Bool in
        return (sharedData.entries[ApplicationSpecificSharedDataKeys.callListSettings]?.get(CallListSettings.self) ?? CallListSettings.defaultSettings).showTab
    }
    |> distinctUntilChanged
}

private func ecoNewsTabAvailable(context: AccountContext) -> Signal<Bool, NoError> {
    return context.engine.data.subscribe(
        TelegramEngine.EngineData.Item.Configuration.App(),
        TelegramEngine.EngineData.Item.Peer.Peer(id: context.account.peerId)
    )
    |> map { appConfiguration, peer -> Bool in
        return isNewsFeedEnabled(appConfiguration: appConfiguration, isPremium: peer?.isPremium ?? false)
    }
    |> distinctUntilChanged
}

private func ecoTabsEntries(strings: PresentationStrings, featureStrings: EcoSettingsStrings, legacyStrings: EcoStrings, callsShown: Bool, newsAvailable: Bool, environment: EcoFeatureEnvironment) -> [EcoTabsEntry] {
    let preferences = EcoPreferences.shared
    var entries: [EcoTabsEntry] = [.header(text: featureStrings.get(.tabsOrderHeader))]
    var index = 0
    for tab in preferences.tabOrder {
        if tab == .news && !newsAvailable {
            continue
        }
        let isShown = tab == .calls ? callsShown : preferences.isTabShown(tab)
        entries.append(.tab(index: index, row: EcoTabRow(tab: tab, title: ecoRootTabTitle(tab, strings: strings), isShown: isShown)))
        index += 1
    }
    entries.append(.tabsFooter(text: featureStrings.get(.tabsOrderFooter)))

    let sections = ecoFeatureSections(.tabs, strings: featureStrings, legacyStrings: legacyStrings, environment: environment)
    for (sectionIndex, section) in sections.enumerated() {
        let sectionId = Int32(sectionIndex + 1)
        for (toggleIndex, toggle) in section.toggles.enumerated() {
            entries.append(.option(section: sectionId, index: toggleIndex, id: toggle.id, title: toggle.title, value: toggle.value))
        }
        if let footer = section.footer {
            entries.append(.optionFooter(section: sectionId, text: footer))
        }
    }
    return entries
}

private func ecoReorderedTabs(_ visible: [EcoRootTab]) -> [EcoRootTab] {
    var result = visible
    for (index, tab) in EcoPreferences.shared.tabOrder.enumerated() where !result.contains(tab) {
        result.insert(tab, at: min(index, result.count))
    }
    return result
}

func ecoTabsController(context: AccountContext) -> ViewController {
    let preferences = EcoPreferences.shared
    let accountManager = context.sharedContext.accountManager
    let toggles = Atomic<[EcoFeatureToggle]>(value: [])

    let arguments = EcoTabsArguments(toggleTab: { tab in
        switch tab {
        case .calls:
            let _ = updateCallListSettingsInteractively(accountManager: accountManager, { settings in
                return settings.withUpdatedShowTab(!settings.showTab)
            }).startStandalone()
        case .contacts, .news:
            preferences.setTabShown(tab, !preferences.isTabShown(tab))
        case .chats, .settings:
            break
        }
    }, toggleOption: { id, value in
        toggles.with({ $0 }).first(where: { $0.id == id })?.apply(value)
    })

    let signal = combineLatest(queue: .mainQueue(), Signal<Void, NoError>.single(Void()) |> then(ecoSettingsChanges()), context.sharedContext.presentationData, ecoCallsTabShown(context: context), ecoNewsTabAvailable(context: context), ecoFeatureEnvironment(context: context))
    |> map { _, presentationData, callsShown, newsAvailable, environment -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let languageCode = presentationData.strings.baseLanguageCode
        let featureStrings = EcoSettingsStrings(languageCode: languageCode)
        let legacyStrings = EcoStrings(languageCode: languageCode)
        let _ = toggles.swap(ecoFeatureSections(.tabs, strings: featureStrings, legacyStrings: legacyStrings, environment: environment).flatMap { $0.toggles })
        let entries = ecoTabsEntries(strings: presentationData.strings, featureStrings: featureStrings, legacyStrings: legacyStrings, callsShown: callsShown, newsAvailable: newsAvailable, environment: environment)
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(EcoFeatureCategory.tabs.title(featureStrings)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, ensureVisibleItemTag: nil, initialScrollToItem: nil)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    controller.setReorderEntry({ (fromIndex: Int, toIndex: Int, entries: [EcoTabsEntry]) -> Signal<Bool, NoError> in
        var tabs: [EcoRootTab] = []
        var rowIndices: [Int] = []
        for (index, entry) in entries.enumerated() {
            if case let .tab(_, row) = entry {
                tabs.append(row.tab)
                rowIndices.append(index)
            }
        }
        guard let fromRow = rowIndices.firstIndex(of: fromIndex), !tabs.isEmpty else {
            return .single(false)
        }
        let toRow = min(max(rowIndices.filter { $0 < toIndex }.count, 0), tabs.count - 1)
        if toRow == fromRow {
            return .single(false)
        }
        let moved = tabs.remove(at: fromRow)
        tabs.insert(moved, at: toRow)
        preferences.setTabOrder(ecoReorderedTabs(tabs))
        return .single(true)
    })
    return controller
}
