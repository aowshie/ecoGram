import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramPresentationData
import ItemListUI
import AccountContext
import AppBundle
import EcoPreferences
import EcoStrings

private final class EcoProfileMenuArguments {
    let toggleButton: (EcoProfileButton) -> Void
    let toggleAction: (EcoProfileMenuAction) -> Void

    init(toggleButton: @escaping (EcoProfileButton) -> Void, toggleAction: @escaping (EcoProfileMenuAction) -> Void) {
        self.toggleButton = toggleButton
        self.toggleAction = toggleAction
    }
}

private enum EcoProfileMenuEntry: ItemListNodeEntry {
    case header(section: Int32, text: String)
    case button(index: Int, button: EcoProfileButton, title: String, isShown: Bool)
    case action(index: Int, action: EcoProfileMenuAction, title: String, isShown: Bool)
    case footer(section: Int32, text: String)

    var section: ItemListSectionId {
        switch self {
        case let .header(section, _), let .footer(section, _):
            return section
        case .button:
            return 0
        case .action:
            return 1
        }
    }

    var stableId: String {
        switch self {
        case let .header(section, _):
            return "header.\(section)"
        case let .button(_, button, _, _):
            return "button." + button.rawValue
        case let .action(_, action, _, _):
            return "action." + action.rawValue
        case let .footer(section, _):
            return "footer.\(section)"
        }
    }

    private var sortIndex: (Int32, Int) {
        switch self {
        case let .header(section, _):
            return (section, 0)
        case let .button(index, _, _, _):
            return (0, index + 1)
        case let .action(index, _, _, _):
            return (1, index + 1)
        case let .footer(section, _):
            return (section, Int.max)
        }
    }

    static func <(lhs: EcoProfileMenuEntry, rhs: EcoProfileMenuEntry) -> Bool {
        return lhs.sortIndex < rhs.sortIndex
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! EcoProfileMenuArguments
        switch self {
        case let .header(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .button(_, button, title, isShown):
            return EcoReorderItem(presentationData: presentationData, title: title, icon: ecoProfileButtonIcon(button), isChecked: isShown, sectionId: self.section, toggle: {
                arguments.toggleButton(button)
            })
        case let .action(_, action, title, isShown):
            return EcoReorderItem(presentationData: presentationData, title: title, icon: ecoProfileMenuIcon(action), isChecked: isShown, sectionId: self.section, toggle: {
                arguments.toggleAction(action)
            })
        case let .footer(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

private func ecoProfileButtonIcon(_ button: EcoProfileButton) -> UIImage? {
    let name: String
    switch button {
    case .message:
        name = "MessageBubble"
    case .call:
        name = "Call"
    case .videoCall:
        name = "VideoCall"
    case .mute:
        name = "Muted"
    case .search:
        name = "Search"
    }
    return UIImage(bundleImageName: "Chat/Context Menu/" + name)
}

private func ecoProfileButtonTitle(_ button: EcoProfileButton, strings: PresentationStrings) -> String {
    switch button {
    case .message:
        return strings.PeerInfo_ButtonMessage
    case .call:
        return strings.PeerInfo_ButtonCall
    case .videoCall:
        return strings.PeerInfo_ButtonVideoCall
    case .mute:
        return strings.PeerInfo_ButtonMute
    case .search:
        return strings.PeerInfo_ButtonSearch
    }
}

private func ecoProfileMenuIcon(_ action: EcoProfileMenuAction) -> UIImage? {
    let name: String
    switch action {
    case .changeWallpaper:
        name = "ApplyTheme"
    case .startSecretChat:
        name = "Lock"
    case .shareContact:
        name = "Forward"
    case .copyLink:
        name = "Link"
    case .sendGift:
        name = "Gift"
    case .translate:
        name = "Translate"
    case .boost:
        name = "Boost"
    case .archivedStories:
        name = "Archive"
    case .statistics:
        name = "Statistics"
    case .autoDelete:
        name = "Timer"
    case .sharing:
        name = "ForwardDisable"
    case .report:
        name = "Report"
    case .clearMessages:
        name = "ClearMessages"
    case .block:
        name = "Restrict"
    case .leave:
        name = "Logout"
    }
    return UIImage(bundleImageName: "Chat/Context Menu/" + name)
}

private func ecoProfileMenuTitle(_ action: EcoProfileMenuAction, scope: EcoProfileMenuScope, strings: PresentationStrings) -> String {
    switch action {
    case .changeWallpaper:
        return strings.UserInfo_ChangeWallpaper
    case .startSecretChat:
        return strings.UserInfo_StartSecretChat
    case .shareContact:
        return strings.Profile_ShareContactButton
    case .copyLink:
        return strings.Conversation_ContextMenuCopyLink
    case .sendGift:
        return strings.Profile_SendGift
    case .translate:
        return strings.Conversation_ContextMenuTranslate
    case .boost:
        return strings.PeerInfo_Channel_Boost
    case .archivedStories:
        return strings.PeerInfo_Channel_ArchivedStories
    case .statistics:
        return strings.ChannelInfo_Stats
    case .autoDelete:
        return strings.PeerInfo_EnableAutoDelete
    case .sharing:
        return strings.PeerInfo_DisableSharing
    case .report:
        return strings.ReportPeer_Report
    case .clearMessages:
        return strings.PeerInfo_ClearMessages
    case .block:
        return strings.Conversation_BlockUser
    case .leave:
        return strings.Channel_LeaveChannel
    }
}

/// How many of a menu's items (and, for the Profile Menu, the header's buttons) are shown, for the settings' summary.
func ecoProfileMenuCounts(_ scope: EcoProfileMenuScope) -> (enabled: Int, total: Int) {
    let preferences = EcoPreferences.shared
    let buttons = scope == .user ? EcoProfileButton.allCases : []
    let enabled = buttons.filter { preferences.isShown($0) }.count + scope.actions.filter { preferences.isShown($0, scope) }.count
    return (enabled, buttons.count + scope.actions.count)
}

/// The Profile Menu (a user's header buttons and ••• menu) or the Channel Menu (a channel's or group's ••• menu).
private func ecoProfileMenuEntries(scope: EcoProfileMenuScope, strings: PresentationStrings, ecoStrings: EcoStrings) -> [EcoProfileMenuEntry] {
    let preferences = EcoPreferences.shared
    var entries: [EcoProfileMenuEntry] = []
    if scope == .user {
        entries.append(.header(section: 0, text: ecoStrings.get(.profileButtonsHeader)))
        for (index, button) in preferences.profileButtonOrder.enumerated() {
            entries.append(.button(index: index, button: button, title: ecoProfileButtonTitle(button, strings: strings), isShown: preferences.isShown(button)))
        }
        entries.append(.footer(section: 0, text: ecoStrings.get(.profileButtonsFooter)))
    }
    entries.append(.header(section: 1, text: ecoStrings.get(.profileMenuHeader)))
    for (index, action) in preferences.menuOrder(scope).enumerated() {
        entries.append(.action(index: index, action: action, title: ecoProfileMenuTitle(action, scope: scope, strings: strings), isShown: preferences.isShown(action, scope)))
    }
    entries.append(.footer(section: 1, text: ecoStrings.get(scope == .user ? .profileMenuFooter : .channelMenuFooter)))
    return entries
}

func ecoProfileMenuController(context: AccountContext, scope: EcoProfileMenuScope) -> ViewController {
    let preferences = EcoPreferences.shared
    let arguments = EcoProfileMenuArguments(toggleButton: { button in
        preferences.setShown(button, !preferences.isShown(button))
    }, toggleAction: { action in
        preferences.setShown(action, scope, !preferences.isShown(action, scope))
    })

    let signal = combineLatest(queue: .mainQueue(), Signal<Void, NoError>.single(Void()) |> then(ecoSettingsChanges()), context.sharedContext.presentationData)
    |> map { _, presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let ecoStrings = EcoStrings(languageCode: presentationData.strings.baseLanguageCode)
        let entries = ecoProfileMenuEntries(scope: scope, strings: presentationData.strings, ecoStrings: ecoStrings)
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(ecoStrings.get(scope == .user ? .profileMenu : .channelMenu)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, ensureVisibleItemTag: nil, initialScrollToItem: nil)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    controller.setReorderEntry({ (fromIndex: Int, toIndex: Int, entries: [EcoProfileMenuEntry]) -> Signal<Bool, NoError> in
        guard fromIndex >= 0, fromIndex < entries.count else {
            return .single(false)
        }
        // Each list reorders within its own section: a row dropped past its section's edge stays at that edge.
        func reorder<T>(_ rows: [(Int, T)], apply: ([T]) -> Void) -> Bool {
            guard let fromRow = rows.firstIndex(where: { $0.0 == fromIndex }) else {
                return false
            }
            let toRow = min(max(rows.filter { $0.0 < toIndex }.count, 0), rows.count - 1)
            if toRow == fromRow {
                return false
            }
            var items = rows.map { $0.1 }
            let moved = items.remove(at: fromRow)
            items.insert(moved, at: toRow)
            apply(items)
            return true
        }
        var buttons: [(Int, EcoProfileButton)] = []
        var actions: [(Int, EcoProfileMenuAction)] = []
        for (index, entry) in entries.enumerated() {
            switch entry {
            case let .button(_, button, _, _):
                buttons.append((index, button))
            case let .action(_, action, _, _):
                actions.append((index, action))
            default:
                break
            }
        }
        switch entries[fromIndex] {
        case .button:
            return .single(reorder(buttons, apply: { preferences.setProfileButtonOrder($0) }))
        case .action:
            return .single(reorder(actions, apply: { preferences.setMenuOrder($0, scope) }))
        default:
            return .single(false)
        }
    })
    return controller
}
