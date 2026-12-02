import Foundation

public enum EcoAllChatsTitleLength: String, CaseIterable {
    case none
    case short
    case long
}

extension EcoPreferences {
    static let folderDefaults: [String: Any] = [
        "compactFolderNames": false,
        "allChatsTitleLengthOverride": EcoAllChatsTitleLength.none.rawValue,
        "allChatsHidden": false,
        "rememberLastFolder": false
    ]

    public var compactFolderNames: Bool {
        get { return self.bool("compactFolderNames") }
        set { self.setOption(newValue, "compactFolderNames") }
    }

    public var allChatsTitleLength: EcoAllChatsTitleLength {
        get { return self.choice("allChatsTitleLengthOverride", fallback: .none) }
        set { self.setOption(newValue.rawValue, "allChatsTitleLengthOverride") }
    }

    public var allChatsHidden: Bool {
        get { return self.bool("allChatsHidden") }
        set { self.setOption(newValue, "allChatsHidden") }
    }

    public var rememberLastFolder: Bool {
        get { return self.bool("rememberLastFolder") }
        set { self.setOption(newValue, "rememberLastFolder") }
    }

    public func lastFolder(accountId: Int64) -> Int32? {
        let folders = self.defaults.dictionary(forKey: "lastAccountFolders") ?? [:]
        return (folders[String(accountId)] as? NSNumber)?.int32Value
    }

    public func setLastFolder(_ folderId: Int32?, accountId: Int64) {
        var folders = self.defaults.dictionary(forKey: "lastAccountFolders") ?? [:]
        folders[String(accountId)] = folderId.map { NSNumber(value: $0) }
        self.defaults.set(folders, forKey: "lastAccountFolders")
    }
}
