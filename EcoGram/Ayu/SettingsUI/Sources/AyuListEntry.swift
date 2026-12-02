import Foundation
import EcoListUI

enum AyuListAction: Hashable {
    case manageStorage
    case addException
    case deleteExceptions
    case removeException
}

typealias AyuListEntry = EcoListEntry<AyuListAction>
typealias AyuListArguments = EcoListArguments<AyuListAction>
