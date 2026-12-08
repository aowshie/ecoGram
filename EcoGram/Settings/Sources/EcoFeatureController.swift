import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import AccountContext
import PresentationDataUtils
import UndoUI
import EcoPreferences
import EcoStrings
import EcoListUI

private func ecoProfileV2Enabled(context: AccountContext) -> Signal<Bool, NoError> {
    return context.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.experimentalUISettings])
    |> map { sharedData -> Bool in
        return (sharedData.entries[ApplicationSpecificSharedDataKeys.experimentalUISettings]?.get(ExperimentalUISettings.self) ?? ExperimentalUISettings.defaultSettings).profileV2
    }
    |> distinctUntilChanged
}

func ecoFeatureEnvironment(context: AccountContext) -> Signal<EcoFeatureEnvironment, NoError> {
    let accountManager = context.sharedContext.accountManager
    return combineLatest(ecoProfileV2Enabled(context: context), ecoCallsTabShown(context: context), ecoNewsTabAvailable(context: context))
    |> map { profileV2, callsTabShown, newsTabAvailable -> EcoFeatureEnvironment in
        return EcoFeatureEnvironment(profileV2: profileV2, setProfileV2: { value in
            let _ = updateExperimentalUISettingsInteractively(accountManager: accountManager, { settings in
                var settings = settings
                settings.profileV2 = value
                return settings
            }).startStandalone()
        }, callsTabShown: callsTabShown, newsTabAvailable: newsTabAvailable)
    }
}

private func ecoFeatureEntries(_ sections: [EcoFeatureSection]) -> [EcoSettingsEntry] {
    var entries: [EcoSettingsEntry] = []
    var order = 0
    func next() -> Int {
        order += 1
        return order
    }
    for (index, section) in sections.enumerated() {
        let id = Int32(index)
        if let header = section.header {
            entries.append(.header(section: id, order: next(), text: header))
        }
        switch section.content {
        case let .toggles(toggles):
            for toggle in toggles {
                entries.append(.toggle(section: id, order: next(), key: toggle.id, title: toggle.title, value: toggle.value, enabled: true))
            }
        case let .choice(choice):
            for option in choice.options {
                entries.append(.choice(section: id, order: next(), key: choice.id, value: option.value, title: option.title, selected: option.value == choice.selected))
            }
        case let .slider(slider):
            entries.append(.slider(section: id, order: next(), key: slider.id, value: slider.value, range: slider.range))
        }
        if let footer = section.footer {
            entries.append(.notice(section: id, order: next(), text: footer))
        }
    }
    return entries
}

func ecoPresentRestartNotice(context: AccountContext, in controller: ViewController) {
    guard !controller.ecoHasRestartNotice else {
        return
    }
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    let strings = EcoSettingsStrings(languageCode: presentationData.strings.baseLanguageCode)
    controller.present(UndoOverlayController(presentationData: presentationData, content: .info(title: nil, text: strings.get(.restartRequired), timeout: nil, customUndoText: strings.get(.restartNow)), elevatedLayout: false, action: { action in
        if case .undo = action {
            exit(0)
        }
        return false
    }), in: .current)
}

func ecoFeatureController(_ category: EcoFeatureCategory, context: AccountContext) -> ViewController {
    let sections = Atomic<[EcoFeatureSection]>(value: [])
    var restartNoticeImpl: (() -> Void)?
    let arguments = EcoListArguments<EcoSettingsAction>(context: context, toggle: { key, value in
        guard let toggle = sections.with({ $0 }).flatMap({ $0.toggles }).first(where: { $0.id == key }) else {
            return
        }
        toggle.apply(value)
        if toggle.requiresRestart {
            restartNoticeImpl?()
        }
    }, slide: { key, value in
        for section in sections.with({ $0 }) {
            if case let .slider(slider) = section.content, slider.id == key {
                slider.apply(value)
                if slider.requiresRestart {
                    restartNoticeImpl?()
                }
            }
        }
    }, choose: { key, value in
        for section in sections.with({ $0 }) {
            if case let .choice(choice) = section.content, choice.id == key, choice.selected != value {
                choice.apply(value)
                if choice.requiresRestart {
                    restartNoticeImpl?()
                }
            }
        }
    }, perform: { _ in })

    let signal = combineLatest(Signal<Void, NoError>.single(Void()) |> then(ecoSettingsChanges()), context.sharedContext.presentationData, ecoFeatureEnvironment(context: context))
    |> map { _, presentationData, environment -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let languageCode = presentationData.strings.baseLanguageCode
        let strings = EcoSettingsStrings(languageCode: languageCode)
        let current = ecoFeatureSections(category, strings: strings, legacyStrings: EcoStrings(languageCode: languageCode), environment: environment)
        let _ = sections.swap(current)
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(category.title(strings)), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: ecoFeatureEntries(current), style: .blocks, ensureVisibleItemTag: nil, initialScrollToItem: nil)
        return (controllerState, (listState, arguments))
    }
    let controller = ItemListController(context: context, state: signal)
    restartNoticeImpl = { [weak controller] in
        if let controller {
            ecoPresentRestartNotice(context: context, in: controller)
        }
    }
    return controller
}

private extension ViewController {
    var ecoHasRestartNotice: Bool {
        var found = false
        self.forEachController { controller in
            if controller is UndoOverlayController {
                found = true
                return false
            }
            return true
        }
        return found
    }
}
