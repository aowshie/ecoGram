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
        case streakText
        case streakAtRisk
    }

    private static let table: [Key: (en: String, ru: String, ja: String)] = [
        .profileId: ("ID", "ID", "ID"),
        .profileIdCopied: ("ID copied to clipboard.", "ID скопирован.", "IDをコピーしました。"),
        .dataCenter: ("Data Center", "Дата-центр", "データセンター"),
        .dataCenterUnknown: ("Unknown", "Неизвестен", "不明"),
        .createdOn: ("Created", "Создан", "作成日"),
        .registeredOn: ("Registered", "Регистрация", "登録日"),
        .integrationCopied: ("Link copied to clipboard.", "Ссылка скопирована в буфер обмена.", "リンクをクリップボードにコピーしました。"),
        .streakText: ("You and {name} have been chatting for {days} in a row", "Вы общаетесь с {name} уже {days} подряд", "{name}さんと{days}連続でやり取りしています"),
        .streakAtRisk: ("Write to each other today, or the streak ends at midnight.", "Напишите друг другу сегодня, иначе серия сгорит в полночь.", "今日お互いにメッセージを送らないと、深夜0時に連続記録が途切れます。")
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

    /// "You and Anna have been chatting for 12 days in a row", the days in the language's plural form.
    public func streakText(name: String, days: Int) -> String {
        return self.get(.streakText).replacingOccurrences(of: "{name}", with: name).replacingOccurrences(of: "{days}", with: self.days(days))
    }

    private func days(_ count: Int) -> String {
        switch self.strings.languageCode {
        case "ru":
            let mod10 = count % 10
            let mod100 = count % 100
            let word: String
            if mod10 == 1 && mod100 != 11 {
                word = "день"
            } else if (2 ... 4).contains(mod10) && !(12 ... 14).contains(mod100) {
                word = "дня"
            } else {
                word = "дней"
            }
            return "\(count) \(word)"
        case "ja":
            return "\(count)日"
        default:
            return count == 1 ? "1 day" : "\(count) days"
        }
    }
}
