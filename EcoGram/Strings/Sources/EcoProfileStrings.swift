import Foundation

public struct EcoProfileStrings {
    public enum Key: CaseIterable {
        case profileId
        case profileIdCopied
        case dataCenter
        case dataCenterUnknown
        case createdOn
        case registeredOn
        case integrationCopied
    }

    private static let table: [Key: (en: String, ru: String, ja: String)] = [
        .profileId: ("ID", "ID", "ID"),
        .profileIdCopied: ("ID copied to clipboard.", "ID скопирован.", "IDをコピーしました。"),
        .dataCenter: ("Data Center", "Дата-центр", "データセンター"),
        .dataCenterUnknown: ("Unknown", "Неизвестен", "不明"),
        .createdOn: ("Created", "Создан", "作成日"),
        .registeredOn: ("Registered", "Регистрация", "登録日"),
        .integrationCopied: ("Link copied to clipboard.", "Ссылка скопирована в буфер обмена.", "リンクをクリップボードにコピーしました。")
    ]

    private let strings: EcoStrings

    public init(languageCode: String) {
        self.strings = EcoStrings(languageCode: languageCode)
    }

    public func get(_ key: Key) -> String {
        guard let entry = EcoProfileStrings.table[key] else {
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
