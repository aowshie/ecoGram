import Foundation

public enum EcoTranslationService: String, CaseIterable {
    case telegram = "default"
    case google = "gtranslate"
    case system
}

extension EcoPreferences {
    static let translationDefaults: [String: Any] = [
        "translationBackend": EcoTranslationService.telegram.rawValue,
        "quickTranslateButton": false
    ]

    public var translationService: EcoTranslationService {
        get { return self.choice("translationBackend", fallback: .telegram) }
        set { self.setOption(newValue.rawValue, "translationBackend") }
    }

    public var quickTranslateButton: Bool {
        get { return self.bool("quickTranslateButton") }
        set { self.setOption(newValue, "quickTranslateButton") }
    }

    public func outgoingTranslationLanguage(peerId: Int64) -> String? {
        return (self.defaults.dictionary(forKey: "outgoingLanguageTranslation") ?? [:])[String(peerId)] as? String
    }

    public func setOutgoingTranslationLanguage(_ language: String?, peerId: Int64) {
        var languages = self.defaults.dictionary(forKey: "outgoingLanguageTranslation") ?? [:]
        languages[String(peerId)] = language
        self.defaults.set(languages, forKey: "outgoingLanguageTranslation")
    }
}
