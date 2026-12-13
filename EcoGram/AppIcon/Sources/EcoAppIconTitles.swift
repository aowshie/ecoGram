import Foundation

/// Titles of the ecoGram alternate app icons that Telegram's own strings do not name.
public enum EcoAppIconTitles {
    private static let table: [String: (en: String, ru: String, ja: String)] = [
        "EcoBlue": ("Blue", "Синяя", "ブルー"),
        "EcoMidnight": ("Midnight", "Полночь", "ミッドナイト"),
        "EcoGold": ("Gold", "Золото", "ゴールド"),
        "EcoDarkPlain": ("Plain Night", "Чистая ночь", "シンプル ナイト"),
        "EcoLightPlain": ("Plain Day", "Чистый день", "シンプル デイ"),
        "EcoBluePlain": ("Plain Blue", "Чистая синяя", "シンプル ブルー"),
        "EcoMidnightPlain": ("Plain Midnight", "Чистая полночь", "シンプル ミッドナイト"),
        "EcoGoldPlain": ("Plain Gold", "Чистое золото", "シンプル ゴールド")
    ]

    public static func title(_ name: String, languageCode: String) -> String {
        guard let entry = self.table[name] else {
            return name
        }
        if languageCode.hasPrefix("ru") {
            return entry.ru
        } else if languageCode.hasPrefix("ja") {
            return entry.ja
        } else {
            return entry.en
        }
    }
}
