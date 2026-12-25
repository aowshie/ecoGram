import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting
import ItemListUI
import AccountContext
import ContextUI
import AppBundle
import AyuHistory
import EcoStrings

private struct AyuEditVersion: Equatable {
    let index: Int
    let label: String
    let text: String
}

/// Every version is a card of its own, headed by when it was written.
private enum AyuEditHistoryEntry: ItemListNodeEntry {
    case header(AyuEditVersion)
    case text(AyuEditVersion)

    var section: ItemListSectionId {
        switch self {
        case let .header(version), let .text(version):
            return Int32(version.index)
        }
    }

    var stableId: Int {
        switch self {
        case let .header(version):
            return version.index * 2
        case let .text(version):
            return version.index * 2 + 1
        }
    }

    static func <(lhs: AyuEditHistoryEntry, rhs: AyuEditHistoryEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        switch self {
        case let .header(version):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: version.label.uppercased(), sectionId: self.section)
        case let .text(version):
            return ItemListMultilineTextItem(presentationData: presentationData, text: version.text, enabledEntityTypes: [], sectionId: self.section, style: .blocks, systemStyle: .glass, longTapAction: {
                UIPasteboard.general.string = version.text
            })
        }
    }
}

private func ayuEditVersions(records: [AyuHistoryRecord], currentText: String, strings: EcoStrings, date: (Int32) -> String) -> [AyuEditVersion] {
    guard let first = records.first else {
        return []
    }
    var versions: [AyuEditVersion] = []
    versions.append(AyuEditVersion(index: 0, label: "\(strings.get(.editOriginal)) · \(date(first.sentAt))", text: first.text))
    for (offset, record) in records.enumerated() {
        let text = offset == records.count - 1 ? currentText : (record.replacementText ?? "")
        let label = offset == records.count - 1 ? strings.get(.editCurrent) : strings.get(.editEdited)
        versions.append(AyuEditVersion(index: offset + 1, label: "\(label) · \(date(record.savedAt))", text: text))
    }
    return versions
}

func ayuEditHistoryController(context: AccountContext, records: [AyuHistoryRecord], currentText: String) -> ViewController {
    let signal = context.sharedContext.presentationData
    |> map { presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let strings = EcoStrings(languageCode: presentationData.strings.baseLanguageCode)
        let entries = ayuEditVersions(records: records, currentText: currentText, strings: strings, date: { timestamp in
            return stringForMediumDate(timestamp: timestamp, strings: presentationData.strings, dateTimeFormat: presentationData.dateTimeFormat)
        }).flatMap { [AyuEditHistoryEntry.header($0), .text($0)] }
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(strings.get(.editHistory)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, ensureVisibleItemTag: nil, initialScrollToItem: nil)
        return (controllerState, (listState, ()))
    }
    return ItemListController(context: context, state: signal)
}

public func ayuEditHistoryContextItem(context: AccountContext, messageId: EngineMessage.Id, currentText: String, title: String, push: @escaping (ViewController) -> Void) -> ContextMenuItem? {
    guard messageId.namespace == Namespaces.Message.Cloud else {
        return nil
    }
    let store = ayuHistoryStore(context: context)
    guard store.hasEditRecords(peerId: messageId.peerId.toInt64(), messageId: messageId.id) else {
        return nil
    }
    return .action(ContextMenuActionItem(text: title, icon: { theme in
        return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Time"), color: theme.actionSheet.primaryTextColor)
    }, action: { _, f in
        f(.default)
        store.loadEditRecords(peerId: messageId.peerId.toInt64(), messageId: messageId.id, completion: { records in
            guard !records.isEmpty else {
                return
            }
            push(ayuEditHistoryController(context: context, records: records, currentText: currentText))
        })
    }))
}
