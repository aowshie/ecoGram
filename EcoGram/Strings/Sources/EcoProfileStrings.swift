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
        case streakNextLevel
        case streakLastLevel
        case streakLevelOpen
        case streakLevelLocked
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
        .streakAtRisk: ("Write to each other today, or the streak ends at midnight.", "Напишите друг другу сегодня, иначе серия сгорит в полночь.", "今日お互いにメッセージを送らないと、深夜0時に連続記録が途切れます。"),
        .streakNextLevel: ("{days} until the next fire", "Ещё {days} до следующего огонька", "次の炎まであと{days}"),
        .streakLastLevel: ("You have the last fire. Nothing left to unlock!", "Это последний огонёк, открыты все!", "最後の炎です。すべて解放しました！"),
        .streakLevelOpen: ("Unlocked: a streak of {days}", "Открыт: серия {days}", "解放済み：連続{days}"),
        .streakLevelLocked: ("Locked: {days} to go", "Заблокирован: ещё {days}", "未解放：あと{days}")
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

    /// A streak string with a number of days in it.
    public func streakLevelText(_ key: Key, days: Int) -> String {
        return self.get(key).replacingOccurrences(of: "{days}", with: self.days(days))
    }

    public func streakDays(_ count: Int) -> String {
        return self.days(count)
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
