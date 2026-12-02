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
    return ecoProfileV2Enabled(context: context)
    |> map { profileV2 -> EcoFeatureEnvironment in
        return EcoFeatureEnvironment(profileV2: profileV2, setProfileV2: { value in
            let _ = updateExperimentalUISettingsInteractively(accountManager: accountManager, { settings in
                var settings = settings
                settings.profileV2 = value
                return settings
            }).startStandalone()
        })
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

func ecoFeatureController(_ category: EcoFeatureCategory, context: AccountContext) -> ViewController {
    let sections = Atomic<[EcoFeatureSection]>(value: [])
    let arguments = EcoListArguments<EcoSettingsAction>(context: context, toggle: { key, value in
        sections.with { $0 }.flatMap { $0.toggles }.first(where: { $0.id == key })?.apply(value)
    }, slide: { key, value in
        for section in sections.with({ $0 }) {
            if case let .slider(slider) = section.content, slider.id == key {
                slider.apply(value)
            }
        }
    }, choose: { key, value in
        for section in sections.with({ $0 }) {
            if case let .choice(choice) = section.content, choice.id == key {
                choice.apply(value)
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
    return ItemListController(context: context, state: signal)
}
