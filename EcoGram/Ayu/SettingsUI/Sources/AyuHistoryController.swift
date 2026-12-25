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
import EcoStorage

private enum AyuHistorySection: Int32 {
    case history
    case storage
}

private enum AyuHistoryToggle: String {
    case saveDeleted
    case saveEdited
    case saveChannelEdits
    case saveSelfDestructing
    case saveBots
}

private func ayuHistoryEntries(strings: EcoStrings, presentationStrings: PresentationStrings) -> [AyuListEntry] {
    let settings = AyuSettings.shared
    let history = AyuHistorySection.history.rawValue
    let storage = AyuHistorySection.storage.rawValue
    var entries: [AyuListEntry] = []
    var order = 0
    func next() -> Int {
        order += 1
        return order
    }

    entries.append(.toggle(section: history, order: next(), key: AyuHistoryToggle.saveDeleted.rawValue, title: strings.get(.historySaveDeleted), value: settings.saveDeletedMessages, enabled: true))
    entries.append(.toggle(section: history, order: next(), key: AyuHistoryToggle.saveSelfDestructing.rawValue, title: strings.get(.historySaveSelfDestructing), value: settings.saveSelfDestructing, enabled: settings.saveDeletedMessages))
    entries.append(.toggle(section: history, order: next(), key: AyuHistoryToggle.saveEdited.rawValue, title: strings.get(.historySaveEdited), value: settings.saveEditedMessages, enabled: true))
    entries.append(.disclosure(section: history, order: next(), action: .groupEdits, title: strings.get(.historySaveGroupEdits), label: ayuGroupEditsLabel(presentationStrings)))
    entries.append(.toggle(section: history, order: next(), key: AyuHistoryToggle.saveChannelEdits.rawValue, title: strings.get(.historySaveChannelEdits), value: settings.saveChannelEdits, enabled: settings.saveEditedMessages))
    entries.append(.toggle(section: history, order: next(), key: AyuHistoryToggle.saveBots.rawValue, title: strings.get(.historySaveBots), value: settings.saveInBots, enabled: settings.saveDeletedMessages || settings.saveEditedMessages))
    entries.append(.notice(section: history, order: next(), text: strings.get(.historyFooter)))
    entries.append(.disclosure(section: storage, order: next(), action: .manageStorage, title: strings.get(.manageStorage), label: ""))

    return entries
}

private func ayuApplyHistoryToggle(_ key: String, _ value: Bool) {
    let settings = AyuSettings.shared
    switch AyuHistoryToggle(rawValue: key) {
    case .saveDeleted:
        settings.saveDeletedMessages = value
    case .saveEdited:
        settings.saveEditedMessages = value
    case .saveChannelEdits:
        settings.saveChannelEdits = value
    case .saveSelfDestructing:
        settings.saveSelfDestructing = value
    case .saveBots:
        settings.saveInBots = value
    case .none:
        break
    }
}

public func ayuHistoryController(context: AccountContext) -> ViewController {
    var pushControllerImpl: ((ViewController) -> Void)?

    let arguments = AyuListArguments(context: context, toggle: ayuApplyHistoryToggle, perform: { action in
        switch action {
        case .manageStorage:
            pushControllerImpl?(EcoUsageScreen(context: context))
        case .groupEdits:
            pushControllerImpl?(ayuGroupEditsController(context: context))
        case .addGroupException, .deleteGroupExceptions:
            break
        }
    })

    let signal = combineLatest(Signal<Void, NoError>.single(Void()) |> then(ayuSettingsChanges()), context.sharedContext.presentationData)
    |> map { _, presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let strings = EcoStrings(languageCode: presentationData.strings.baseLanguageCode)
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(strings.get(.historyTitle)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: ayuHistoryEntries(strings: strings, presentationStrings: presentationData.strings), style: .blocks, ensureVisibleItemTag: nil, initialScrollToItem: nil)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] c in
        (controller?.navigationController as? NavigationController)?.pushViewController(c)
    }
    return controller
}

func ayuSettingsChanges() -> Signal<Void, NoError> {
    return Signal { subscriber in
        let observer = NotificationCenter.default.addObserver(forName: AyuSettings.didChange, object: nil, queue: .main, using: { _ in
            subscriber.putNext(Void())
        })
        return ActionDisposable {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}
