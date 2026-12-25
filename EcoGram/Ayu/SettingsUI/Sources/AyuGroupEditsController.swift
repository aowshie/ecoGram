import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import AccountContext
import PresentationDataUtils
import AyuSettings
import EcoStrings
import EcoListUI
import LocalizedPeerData

private enum AyuGroupEditsSection: Int32 {
    case save
    case exceptions
}

private struct AyuGroupException {
    let peer: EnginePeer
    let title: String
    let value: Bool
}

/// The state of the setting as Telegram words it for notifications, like "On, 2 exceptions".
func ayuGroupEditsLabel(_ presentationStrings: PresentationStrings) -> String {
    let settings = AyuSettings.shared
    guard settings.saveEditedMessages else {
        return presentationStrings.Notifications_Off
    }
    let state = settings.saveGroupEdits ? presentationStrings.Notifications_On : presentationStrings.Notifications_Off
    let count = settings.groupEditExceptions.count
    return count == 0 ? state : state + ", " + presentationStrings.Notifications_CategoryExceptions(Int32(count))
}

private func ayuGroupEditsEntries(strings: EcoStrings, presentationStrings: PresentationStrings, exceptions: [AyuGroupException], revealedPeerId: EnginePeer.Id?) -> [AyuListEntry] {
    let settings = AyuSettings.shared
    var entries: [AyuListEntry] = []
    var order = 0
    func next() -> Int {
        order += 1
        return order
    }
    entries.append(.toggle(section: AyuGroupEditsSection.save.rawValue, order: next(), key: "saveGroupEdits", title: strings.get(.historySaveEdited), value: settings.saveGroupEdits, enabled: settings.saveEditedMessages))

    let section = AyuGroupEditsSection.exceptions.rawValue
    entries.append(.header(section: section, order: next(), text: exceptions.isEmpty ? presentationStrings.Autosave_ExceptionsSection : presentationStrings.Notifications_CategoryExceptions(Int32(exceptions.count)).uppercased()))
    entries.append(.addPeer(section: section, order: next(), title: presentationStrings.Autosave_AddException, action: .addGroupException))
    for exception in exceptions {
        entries.append(.peer(section: section, order: next(), peer: exception.peer, value: exception.value ? presentationStrings.Notification_Exceptions_AlwaysOn : presentationStrings.Notification_Exceptions_AlwaysOff, editing: false, revealed: exception.peer.id == revealedPeerId))
    }
    if !exceptions.isEmpty {
        entries.append(.deleteAll(section: section, order: next(), title: presentationStrings.Autosave_DeleteAllExceptions, action: .deleteGroupExceptions))
    }
    entries.append(.notice(section: section, order: next(), text: strings.get(.historyGroupEditsFooter)))
    return entries
}

func ayuGroupEditsController(context: AccountContext) -> ViewController {
    let settings = AyuSettings.shared
    let revealedPeerId = ValuePromise<EnginePeer.Id?>(nil, ignoreRepeated: true)
    var pushControllerImpl: ((ViewController) -> Void)?
    var presentControllerImpl: ((ViewController) -> Void)?

    let arguments = AyuListArguments(context: context, toggle: { _, value in
        settings.saveGroupEdits = value
    }, perform: { action in
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        switch action {
        case .addGroupException:
            let controller = context.sharedContext.makePeerSelectionController(PeerSelectionControllerParams(context: context, filter: [.excludeRecent, .doNotSearchMessages, .removeSearchHeader, .onlyGroups], hasContactSelector: false, title: presentationData.strings.Notifications_AddExceptionTitle))
            controller.peerSelected = { [weak controller] peer, _ in
                // A new exception is the opposite of the setting; one from the list keeps its value.
                if settings.groupEditExceptions[peer.id.toInt64()] == nil {
                    settings.groupEditExceptions[peer.id.toInt64()] = !settings.saveGroupEdits
                }
                controller?.dismiss()
            }
            pushControllerImpl?(controller)
        case .deleteGroupExceptions:
            presentControllerImpl?(textAlertController(context: context, title: nil, text: presentationData.strings.Notification_Exceptions_DeleteAllConfirmation, actions: [
                TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}),
                TextAlertAction(type: .destructiveAction, title: presentationData.strings.Notification_Exceptions_DeleteAll, action: {
                    settings.groupEditExceptions = [:]
                })
            ]))
        case .manageStorage, .groupEdits:
            break
        }
    }, openPeer: { peer in
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let actionSheet = ActionSheetController(presentationData: presentationData)
        func button(_ title: String, color: ActionSheetButtonColor = .accent, value: Bool?) -> ActionSheetButtonItem {
            return ActionSheetButtonItem(title: title, color: color, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
                settings.groupEditExceptions[peer.id.toInt64()] = value
            })
        }
        actionSheet.setItemGroups([
            ActionSheetItemGroup(items: [
                ActionSheetTextItem(title: peer.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder)),
                button(presentationData.strings.Notification_Exceptions_AlwaysOn, value: true),
                button(presentationData.strings.Notification_Exceptions_AlwaysOff, value: false),
                button(presentationData.strings.Notification_Exceptions_RemoveFromExceptions, color: .destructive, value: nil)
            ]),
            ActionSheetItemGroup(items: [
                ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                    actionSheet?.dismissAnimated()
                })
            ])
        ])
        presentControllerImpl?(actionSheet)
    }, removePeer: { peerId in
        settings.groupEditExceptions[peerId.toInt64()] = nil
    }, revealPeer: { peerId, _ in
        revealedPeerId.set(peerId)
    })

    let exceptions = Signal<Void, NoError>.single(Void())
    |> then(ayuSettingsChanges())
    |> mapToSignal { _ -> Signal<[(EnginePeer, Bool)], NoError> in
        let values = settings.groupEditExceptions
        return context.engine.data.get(EngineDataMap(values.keys.map { TelegramEngine.EngineData.Item.Peer.Peer(id: EnginePeer.Id($0)) }))
        |> map { peers in
            return peers.values.compactMap { peer in
                guard let peer, let value = values[peer.id.toInt64()] else {
                    return nil
                }
                return (peer, value)
            }
        }
    }

    let signal = combineLatest(queue: .mainQueue(), exceptions, revealedPeerId.get(), context.sharedContext.presentationData)
    |> map { exceptions, revealedPeerId, presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let strings = EcoStrings(languageCode: presentationData.strings.baseLanguageCode)
        let exceptions = exceptions.map { peer, value in
            return AyuGroupException(peer: peer, title: peer.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder), value: value)
        }.sorted(by: { lhs, rhs in
            let order = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
            return order == .orderedSame ? lhs.peer.id < rhs.peer.id : order == .orderedAscending
        })
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(strings.get(.historySaveGroupEdits)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: ayuGroupEditsEntries(strings: strings, presentationStrings: presentationData.strings, exceptions: exceptions, revealedPeerId: revealedPeerId), style: .blocks, ensureVisibleItemTag: nil, initialScrollToItem: nil, animateChanges: true)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] c in
        (controller?.navigationController as? NavigationController)?.pushViewController(c)
    }
    presentControllerImpl = { [weak controller] c in
        controller?.present(c, in: .window(.root))
    }
    return controller
}
