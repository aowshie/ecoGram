import Foundation
import EcoListUI

enum AyuListAction: Hashable {
    case manageStorage
}

typealias AyuListEntry = EcoListEntry<AyuListAction>
typealias AyuListArguments = EcoListArguments<AyuListAction>
