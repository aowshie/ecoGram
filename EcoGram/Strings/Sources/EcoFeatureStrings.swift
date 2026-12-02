import Foundation

public struct EcoFeatureStrings {
    public enum Key: CaseIterable {
        case callConfirmAudio
        case callConfirmVideo
        case storyWarnTitle
        case storyWarnNotice
        case storyWarnNoticeStealth
    }

    private static let table: [Key: (en: String, ru: String, ja: String)] = [
        .callConfirmAudio: ("Make a Call?", "Позвонить?", "通話を開始しますか？"),
        .callConfirmVideo: ("Make a Video Call?", "Начать видеозвонок?", "ビデオ通話を開始しますか？"),
        .storyWarnTitle: ("View Story?", "Открыть историю?", "ストーリーを表示しますか？"),
        .storyWarnNotice: ("%@ will be able to see that you viewed their story.", "%@ увидит, что вы посмотрели историю.", "%@ はあなたがストーリーを見たことを確認できます。"),
        .storyWarnNoticeStealth: ("%@ will not see that you viewed their story.", "%@ не увидит, что вы посмотрели историю.", "%@ はあなたがストーリーを見たことを確認できません。")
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

    public func format(_ key: Key, _ value: String) -> String {
        return self.get(key).replacingOccurrences(of: "%@", with: value)
    }
}
