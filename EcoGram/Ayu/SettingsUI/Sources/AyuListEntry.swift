import Foundation
import EcoListUI

enum AyuListAction: Hashable {
    case manageStorage
    case groupEdits
    case addGroupException
    case deleteGroupExceptions
}

typealias AyuListEntry = EcoListEntry<AyuListAction>
typealias AyuListArguments = EcoListArguments<AyuListAction>
