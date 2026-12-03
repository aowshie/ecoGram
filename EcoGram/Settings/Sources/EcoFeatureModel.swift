import Foundation
import EcoPreferences

struct EcoFeatureToggle {
    let id: String
    let title: String
    let value: Bool
    let requiresRestart: Bool
    let apply: (Bool) -> Void

    init(id: String, title: String, value: Bool, requiresRestart: Bool = false, apply: @escaping (Bool) -> Void) {
        self.id = id
        self.title = title
        self.value = value
        self.requiresRestart = requiresRestart
        self.apply = apply
    }

    init(_ title: String, _ path: ReferenceWritableKeyPath<EcoPreferences, Bool>, requiresRestart: Bool = false) {
        let preferences = EcoPreferences.shared
        self.id = "\(path.hashValue)"
        self.title = title
        self.value = preferences[keyPath: path]
        self.requiresRestart = requiresRestart
        self.apply = { preferences[keyPath: path] = $0 }
    }
}

struct EcoFeatureChoiceOption {
    let value: String
    let title: String
}

struct EcoFeatureChoice {
    let id: String
    let options: [EcoFeatureChoiceOption]
    let selected: String
    let requiresRestart: Bool
    let apply: (String) -> Void

    init<T: RawRepresentable & CaseIterable>(_ path: ReferenceWritableKeyPath<EcoPreferences, T>, requiresRestart: Bool = false, title: (T) -> String) where T.RawValue == String {
        let preferences = EcoPreferences.shared
        self.id = "\(path.hashValue)"
        self.requiresRestart = requiresRestart
        self.options = T.allCases.map { EcoFeatureChoiceOption(value: $0.rawValue, title: title($0)) }
        self.selected = preferences[keyPath: path].rawValue
        self.apply = { value in
            if let option = T(rawValue: value) {
                preferences[keyPath: path] = option
            }
        }
    }
}

struct EcoFeatureSlider {
    let id: String
    let value: Int32
    let range: ClosedRange<Int32>
    let requiresRestart: Bool
    let apply: (Int32) -> Void

    init(_ path: ReferenceWritableKeyPath<EcoPreferences, Int32>, range: ClosedRange<Int32>, requiresRestart: Bool = false) {
        let preferences = EcoPreferences.shared
        self.id = "\(path.hashValue)"
        self.requiresRestart = requiresRestart
        self.value = preferences[keyPath: path]
        self.range = range
        self.apply = { preferences[keyPath: path] = $0 }
    }
}

enum EcoFeatureContent {
    case toggles([EcoFeatureToggle])
    case choice(EcoFeatureChoice)
    case slider(EcoFeatureSlider)
}

struct EcoFeatureSection {
    let header: String?
    let content: EcoFeatureContent
    let footer: String?

    init(header: String? = nil, _ content: EcoFeatureContent, footer: String? = nil) {
        self.header = header
        self.content = content
        self.footer = footer
    }

    var toggles: [EcoFeatureToggle] {
        if case let .toggles(toggles) = self.content {
            return toggles
        }
        return []
    }
}

func ecoFeatureCounts(_ sections: [EcoFeatureSection]) -> (enabled: Int, total: Int) {
    let toggles = sections.flatMap { $0.toggles }
    return (toggles.filter { $0.value }.count, toggles.count)
}

func ecoFeatureChoiceSummary(_ sections: [EcoFeatureSection]) -> String? {
    for section in sections {
        if case let .choice(choice) = section.content {
            return choice.options.first(where: { $0.value == choice.selected })?.title
        }
    }
    return nil
}
