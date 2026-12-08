import Foundation
import UIKit
import ContextUI
import TelegramPresentationData
import EcoPreferences

private func ecoProfileMenuAction(title: String, strings: PresentationStrings) -> EcoProfileMenuAction? {
    switch title {
    case strings.UserInfo_ChangeWallpaper:
        return .changeWallpaper
    case strings.UserInfo_StartSecretChat:
        return .startSecretChat
    case strings.Profile_ShareContactButton:
        return .shareContact
    case strings.Profile_SendGift:
        return .sendGift
    case strings.Conversation_ContextMenuTranslate:
        return .translate
    case strings.PeerInfo_Group_Boost, strings.PeerInfo_Channel_Boost:
        return .boost
    case strings.PeerInfo_Channel_ArchivedStories:
        return .archivedStories
    case strings.ChannelInfo_Stats:
        return .statistics
    case strings.PeerInfo_EnableAutoDelete, strings.PeerInfo_AdjustAutoDelete:
        return .autoDelete
    case strings.PeerInfo_DisableSharing, strings.PeerInfo_EnableSharing:
        return .sharing
    case strings.ReportPeer_Report:
        return .report
    case strings.PeerInfo_ClearMessages:
        return .clearMessages
    case strings.Conversation_BlockUser:
        return .block
    case strings.Channel_LeaveChannel, strings.Group_LeaveGroup:
        return .leave
    default:
        return nil
    }
}

/// Applies ecoGram's Profile Menu (a user's) or Channel Menu (a group's or channel's) settings to a More menu, the same
/// for profile v1 and v2.
/// - `copyLink` is ecoGram's own item; it goes with the menu's first group and takes its place in the chosen order.
/// - `movedButtons` are the header's buttons the settings hide; they lead the menu, as Telegram's own folded buttons do.
/// Items the settings know are hidden when unchecked and reordered among the places they already had, so separators,
/// submenus and anything unknown keep Telegram's layout.
public func ecoArrangeProfileMenu(items: inout [ContextMenuItem], scope: EcoProfileMenuScope, strings: PresentationStrings, copyLink: ContextMenuItem?, movedButtons: [ContextMenuItem]) {
    let preferences = EcoPreferences.shared
    var tagged: [(EcoProfileMenuAction?, ContextMenuItem)] = items.map { item in
        if case let .action(action) = item {
            return (ecoProfileMenuAction(title: action.text, strings: strings).flatMap { scope.actions.contains($0) ? $0 : nil }, item)
        }
        return (nil, item)
    }
    if let copyLink {
        let firstSeparator = tagged.firstIndex(where: { entry in
            if case .separator = entry.1 {
                return true
            }
            return false
        }) ?? tagged.count
        tagged.insert((.copyLink, copyLink), at: firstSeparator)
    }

    let order = preferences.menuOrder(scope)
    let rank: (EcoProfileMenuAction) -> Int = { action in
        return order.firstIndex(of: action) ?? Int.max
    }
    let slots = tagged.indices.filter { tagged[$0].0 != nil }
    let sorted = slots.map { tagged[$0] }.sorted { lhs, rhs in
        return rank(lhs.0!) < rank(rhs.0!)
    }
    for (slot, entry) in zip(slots, sorted) {
        tagged[slot] = entry
    }

    var result: [ContextMenuItem] = []
    for (action, item) in tagged {
        if let action, !preferences.isShown(action, scope) {
            continue
        }
        if case .separator = item {
            if result.isEmpty {
                continue
            }
            if case .separator = result[result.count - 1] {
                continue
            }
        }
        result.append(item)
    }
    while let last = result.last, case .separator = last {
        result.removeLast()
    }
    if !movedButtons.isEmpty {
        result = movedButtons + (result.isEmpty ? [] : [.separator]) + result
    }
    items = result
}

/// The More menu's Copy Link: `tg://user?id=` for a user, the public link for a group or channel with a username.
public func ecoProfileLink(userId: Int64?, username: String?) -> String? {
    if let userId {
        return "tg://user?id=\(userId)"
    }
    if let username, !username.isEmpty {
        return "https://t.me/\(username)"
    }
    return nil
}
