import Foundation

extension EcoContextAction {
    var optionKey: String? {
        switch self {
        case .reply:
            return "contextShowReply"
        case .pin:
            return "contextShowPin"
        case .restrict:
            return "contextShowRestrict"
        case .selectFromAuthor:
            return "contextShowSelectFromUser"
        case .saveToFiles:
            return "contextShowSaveMedia"
        case .report:
            return "contextShowReport"
        case .viewReplies:
            return "contextShowMessageReplies"
        case .saveToCloud:
            return "contextShowSaveToCloud"
        case .hideForwardName:
            return "contextShowHideForwardName"
        default:
            return nil
        }
    }
}

extension EcoPreferences {
    static let contextDefaults: [String: Any] = [
        "contextShowReply": true,
        "contextShowPin": true,
        "contextShowRestrict": true,
        "contextShowSelectFromUser": true,
        "contextShowSaveMedia": true,
        "contextShowReport": true,
        "contextShowMessageReplies": true,
        "contextShowSaveToCloud": true,
        "contextShowHideForwardName": true
    ]
}
