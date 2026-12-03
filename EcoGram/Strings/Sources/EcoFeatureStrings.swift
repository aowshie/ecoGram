import Foundation

public struct EcoFeatureStrings {
    public enum Key: CaseIterable {
        case callConfirmAudio
        case callConfirmVideo
    }

    private static let table: [Key: (en: String, ru: String, ja: String)] = [
        .callConfirmAudio: ("Make a Call?", "Позвонить?", "通話を開始しますか？"),
        .callConfirmVideo: ("Make a Video Call?", "Начать видеозвонок?", "ビデオ通話を開始しますか？"),
    ]

    private let strings: EcoStrings

    public init(languageCode: String) {
        self.strings = EcoStrings(languageCode: languageCode)
    }

    public func get(_ key: Key) -> String {
        guard let entry = EcoFeatureStrings.table[key] else {
            return ""
        }
        switch self.strings.languageCode {
        case "ru":
            return entry.ru
        case "ja":
            return entry.ja
        default:
            return entry.en
        }
    }
}
