import Foundation

/// The contents of a chat screen that ecoGram fills itself, as far as the message nodes need to know them.
public protocol EcoChatContents: AnyObject {
    /// Whether incoming messages carry the sender's name and avatar.
    func ecoShowsSender(isGroupOrChannel: Bool) -> Bool
}
