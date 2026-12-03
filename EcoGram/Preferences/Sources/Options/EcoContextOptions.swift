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
        case .report:
            return "contextShowReport"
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
        "contextShowReport": true
    ]
}
