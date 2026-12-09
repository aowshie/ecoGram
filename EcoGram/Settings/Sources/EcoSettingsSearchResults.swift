import Foundation
import UIKit
import TelegramPresentationData
import EcoBadges
import EcoStrings
import EcoListUI

struct EcoSettingsSearchResults {
    let entries: [EcoSettingsEntry]
    let toggles: [String: EcoFeatureToggle]
}

private struct EcoSettingsSearchTarget {
    let action: EcoSettingsAction
    let icon: UIImage?
    let title: String
}

private func ecoSearchMatches(_ text: String?, _ query: String) -> Bool {
    guard let text else {
        return false
    }
    return text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
}

private func ecoSearchSectionMatches(_ section: EcoFeatureSection, _ query: String) -> Bool {
    if ecoSearchMatches(section.header, query) {
        return true
    }
    if case let .choice(choice) = section.content {
        return choice.options.contains(where: { ecoSearchMatches($0.title, query) })
    }
    return false
}

func ecoSettingsSearchResults(query: String, strings: EcoStrings, presentationStrings: PresentationStrings, theme: PresentationTheme, featureSections: (EcoFeatureCategory) -> [EcoFeatureSection]) -> EcoSettingsSearchResults {
    let featureStrings = EcoSettingsStrings(languageCode: strings.languageCode)
    let iconColor = theme.list.itemAccentColor
    var entries: [EcoSettingsEntry] = []
    var toggles: [String: EcoFeatureToggle] = [:]
    var order = 0
    func next() -> Int {
        order += 1
        return order
    }

    let targets = [
        EcoSettingsSearchTarget(action: .dataAndStorage, icon: ecoOutlineIcon("Item List/Icons/Data", color: iconColor), title: presentationStrings.ChatSettings_Title),
        EcoSettingsSearchTarget(action: .selectionPanel, icon: ecoOutlineIcon("Chat/Context Menu/Select", color: iconColor), title: strings.get(.selectionPanel)),
        EcoSettingsSearchTarget(action: .contextMenu, icon: ecoOutlineIcon("Chat/Context Menu/More", color: iconColor), title: strings.get(.contextMenu)),
        EcoSettingsSearchTarget(action: .profileMenu, icon: ecoOutlineIcon("Chat/Context Menu/User", color: iconColor), title: strings.get(.profileMenu)),
        EcoSettingsSearchTarget(action: .channelMenu, icon: ecoOutlineIcon("Chat/Context Menu/Channels", color: iconColor), title: strings.get(.channelMenu)),
        EcoSettingsSearchTarget(action: .badges, icon: ecoCategoryIcon(key: "ecogram.badge.developer", color: iconColor, image: { EcoBadgeImages.image(.developer, side: 24.0) }), title: strings.get(.badgesTitle)),
        EcoSettingsSearchTarget(action: .spy, icon: ecoOutlineIcon("Chat/Context Menu/Eye", color: iconColor), title: strings.get(.spyTitle))
    ].filter { ecoSearchMatches($0.title, query) }
    for target in targets {
        entries.append(.category(section: 0, order: next(), action: target.action, icon: target.icon, title: target.title, subtitle: "", label: ""))
    }

    let categories: [EcoFeatureCategory] = [.messages] + EcoFeatureCategory.interface + EcoFeatureCategory.media + [.other, .integrations]
    for (index, category) in categories.enumerated() {
        let section = Int32(index + 1)
        let title = category.title(featureStrings)
        let sections = featureSections(category)
        let matchedToggles = sections.flatMap { $0.toggles }.filter { ecoSearchMatches($0.title, query) }
        guard ecoSearchMatches(title, query) || !matchedToggles.isEmpty || sections.contains(where: { ecoSearchSectionMatches($0, query) }) else {
            continue
        }
        entries.append(.category(section: section, order: next(), action: .feature(category), icon: ecoOutlineIcon(category.icon, color: iconColor), title: title, subtitle: "", label: ""))
        for toggle in matchedToggles {
            let key = category.rawValue + "." + toggle.id
            toggles[key] = toggle
            entries.append(.toggle(section: section, order: next(), key: key, title: toggle.title, value: toggle.value, enabled: true))
        }
    }

    if entries.isEmpty {
        entries.append(.notice(section: 0, order: next(), text: presentationStrings.ChatList_Search_NoResults))
    }
    return EcoSettingsSearchResults(entries: entries, toggles: toggles)
}
