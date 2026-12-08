import Foundation

public enum EcoSelectionAction: String, CaseIterable {
    case delete
    case shot
    case forward
    case share
    case tag
    case report

    public static let maximumEnabled = 5
    static let enabledByDefault: Set<EcoSelectionAction> = [.delete, .shot, .forward]
}

// Declared in Telegram's own menu order (reply, copy, edit, pin, copy link, forward, report, delete, select), with
// ecoGram's items next to their closest Telegram neighbour. A new action is enabled by default.
public enum EcoContextAction: String, CaseIterable {
    case reply
    case copy
    case edit
    case pin
    case copyLink
    case forward
    case shot
    case shotFromHere
    case report
    case restrict
    case delete
    case select
    case selectFromAuthor
    case editHistory

    static let enabledByDefault: Set<EcoContextAction> = Set(EcoContextAction.allCases)
}
