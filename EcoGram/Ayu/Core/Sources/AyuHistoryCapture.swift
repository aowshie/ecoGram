import Foundation
import Postbox
import AyuSettings
import AyuHistory

struct AyuRetention {
    static let empty = AyuRetention(keptIds: [], retained: [], protectedMediaIds: [])

    let keptIds: Set<MessageId>
    let retained: [StoreMessage]
    let protectedMediaIds: Set<MediaId>
    private let retainedIds: Set<MessageId>
    private let keptGlobalIds: Set<Int32>
    private let retainedGlobalIds: Set<Int32>

    init(keptIds: Set<MessageId>, retained: [StoreMessage], protectedMediaIds: Set<MediaId>) {
        self.keptIds = keptIds
        self.retained = retained
        self.protectedMediaIds = protectedMediaIds
        var retainedIds = Set<MessageId>()
        for message in retained {
            if case let .Id(id) = message.id {
                retainedIds.insert(id)
            }
        }
        self.retainedIds = retainedIds
        self.keptGlobalIds = Set(keptIds.map(\.id))
        self.retainedGlobalIds = Set(retainedIds.map(\.id))
    }

    func isDeletable(_ id: MessageId) -> Bool {
        return !self.keptIds.contains(id)
    }

    func isDeletable(globalId: Int32) -> Bool {
        return !self.keptGlobalIds.contains(globalId)
    }

    func isReported(_ id: MessageId) -> Bool {
        return !self.keptIds.contains(id) && !self.retainedIds.contains(id)
    }

    func isReported(globalId: Int32) -> Bool {
        return !self.keptGlobalIds.contains(globalId) && !self.retainedGlobalIds.contains(globalId)
    }

    func protects(_ media: Media) -> Bool {
        guard let id = media.id else {
            return false
        }
        return self.protectedMediaIds.contains(id)
    }

    func restore(transaction: Transaction) {
        if !self.retained.isEmpty {
            let _ = transaction.addMessages(self.retained, location: .Random)
        }
    }
}

enum AyuHistoryCapture {
    static func retain(transaction: Transaction, mediaBox: MediaBox, ids: [MessageId], isExpired: Bool = false) -> AyuRetention {
        guard !ids.isEmpty else {
            return .empty
        }
        let store = AyuHistoryStore.store(mediaBoxBasePath: mediaBox.basePath)
        var keptIds = Set<MessageId>()
        for id in ids {
            if transaction.getMessage(id)?.ayuIsDeleted == true {
                keptIds.insert(id)
            }
        }
        guard AyuSettings.shared.saveDeletedMessages else {
            return AyuRetention(keptIds: keptIds, retained: [], protectedMediaIds: [])
        }
        let now = Int32(Date().timeIntervalSince1970)
        let mediaLimit = AyuSettings.shared.historyMediaLimitBytes
        var records: [AyuHistoryRecord] = []
        var mediaEntries: [AyuMediaEntry] = []
        var retained: [StoreMessage] = []
        var protectedMediaIds = Set<MediaId>()
        for id in ids where !keptIds.contains(id) {
            guard let message = transaction.getMessage(id), self.isEligible(message: message, transaction: transaction) else {
                continue
            }
            let expires = isExpired || message.ayuIsSelfDestructing
            var media: [Media] = []
            for item in message.media {
                let fits = expires || (mediaLimit > 0 && self.size(of: item, mediaBox: mediaBox) <= mediaLimit)
                guard fits || !ayuIsKeptMedia(item) else {
                    continue
                }
                if let mediaId = item.id {
                    protectedMediaIds.insert(mediaId)
                }
                media.append(item)
            }
            if message.text.isEmpty && media.isEmpty {
                continue
            }
            retained.append(self.retainedMessage(message, media: media, deletedAt: now, isExpired: expires))
            if message.ayuIsMediaExpired {
                continue
            }
            let kind: AyuMediaKind = expires ? .expired : .deleted
            records.append(AyuHistoryRecord(kind: expires ? .expired : .deleted, peerId: id.peerId.toInt64(), messageId: id.id, messageNamespace: id.namespace == Namespaces.Message.Cloud ? nil : id.namespace, sentAt: message.timestamp, savedAt: now, text: message.text, replacementText: nil))
            mediaEntries.append(contentsOf: media.flatMap { ayuKeptMediaEntries($0, kind: kind) })
        }
        store.append(records)
        store.appendMedia(mediaEntries)
        return AyuRetention(keptIds: keptIds, retained: retained, protectedMediaIds: protectedMediaIds)
    }

    static func captureEdit(transaction: Transaction, mediaBox: MediaBox, id: MessageId, updated: StoreMessage) {
        guard AyuSettings.shared.saveEditedMessages, !updated.media.contains(where: { $0 is TelegramMediaAction }), let edited = updated.attributes.lazy.compactMap({ $0 as? EditedMessageAttribute }).first, !edited.isHidden else {
            return
        }
        guard let message = transaction.getMessage(id), !message.ayuIsDeleted, !message.text.isEmpty, message.text != updated.text, self.isEligible(message: message, transaction: transaction) else {
            return
        }
        let peer = transaction.getPeer(id.peerId)
        if let channel = peer as? TelegramChannel, case .broadcast = channel.info {
            guard AyuSettings.shared.saveChannelEdits else {
                return
            }
        } else if peer is TelegramGroup || peer is TelegramChannel {
            guard AyuSettings.shared.savesEdits(inGroup: id.peerId.toInt64()) else {
                return
            }
        }
        let store = AyuHistoryStore.store(mediaBoxBasePath: mediaBox.basePath)
        store.append([AyuHistoryRecord(kind: .edited, peerId: id.peerId.toInt64(), messageId: id.id, sentAt: message.timestamp, savedAt: edited.date, text: message.text, replacementText: updated.text)])
    }

    static func keepSelfDestructing(transaction: Transaction, mediaBox: MediaBox, message: Message, isRemove: Bool) -> Bool {
        guard message.ayuKeepsSelfDestructing else {
            return false
        }
        if message.id.peerId.namespace == Namespaces.Peer.SecretChat {
            return self.deleteSecretMessages(transaction: transaction, mediaBox: mediaBox, ids: [message.id], isExpired: true)
        }
        guard message.id.namespace == Namespaces.Message.Cloud else {
            return false
        }
        if isRemove {
            let retention = self.retain(transaction: transaction, mediaBox: mediaBox, ids: [message.id], isExpired: true)
            guard !retention.retained.isEmpty else {
                return false
            }
            _internal_deleteMessages(transaction: transaction, mediaBox: mediaBox, ids: [message.id])
            retention.restore(transaction: transaction)
            return true
        }
        let timeout = message.attributes.compactMap({ ($0 as? AutoclearTimeoutMessageAttribute)?.timeout ?? ($0 as? AutoremoveTimeoutMessageAttribute)?.timeout }).first ?? 0
        self.expireSelfDestructing(transaction: transaction, mediaBox: mediaBox, message: message, timeout: timeout)
        return true
    }

    static func addSelfDestructSpoiler(attributes: inout [MessageAttribute], peerId: PeerId, isOutgoing: Bool = false) {
        guard AyuSettings.shared.keepsSelfDestructingMedia, !isOutgoing, peerId.namespace != Namespaces.Peer.SecretChat else {
            return
        }
        if !attributes.contains(where: { $0 is MediaSpoilerMessageAttribute }) {
            attributes.append(MediaSpoilerMessageAttribute())
        }
    }

    static func deleteDetected(transaction: Transaction, mediaBox: MediaBox, id: MessageId) {
        let retention = self.retain(transaction: transaction, mediaBox: mediaBox, ids: [id])
        guard retention.isDeletable(id) else {
            return
        }
        _internal_deleteMessages(transaction: transaction, mediaBox: mediaBox, ids: [id])
        retention.restore(transaction: transaction)
    }

    /// Deletes messages of a secret chat that the other side deleted or that expired, except for what is kept. Returns
    /// whether anything is kept.
    @discardableResult
    static func deleteSecretMessages(transaction: Transaction, mediaBox: MediaBox, ids: [MessageId], isExpired: Bool = false) -> Bool {
        let retention = self.retain(transaction: transaction, mediaBox: mediaBox, ids: ids, isExpired: isExpired)
        let deletedIds = ids.filter { retention.isDeletable($0) }
        // Deleting a secret chat's message also erases its files, so the kept ones are left out here.
        var resourceIds: [MediaResourceId] = []
        for id in deletedIds {
            for media in transaction.getMessage(id)?.effectiveMedia ?? [] where !retention.protects(media) {
                addMessageMediaResourceIdsToRemove(media: media, resourceIds: &resourceIds)
            }
        }
        if !resourceIds.isEmpty {
            let _ = mediaBox.removeCachedResources(Array(Set(resourceIds)), force: true).startStandalone()
        }
        _internal_deleteMessages(transaction: transaction, mediaBox: mediaBox, ids: deletedIds, deleteMedia: false)
        retention.restore(transaction: transaction)
        return !retention.retained.isEmpty || !retention.keptIds.isEmpty
    }

    /// The other side cleared or deleted the secret chat. Returns whether anything is kept.
    @discardableResult
    static func clearSecretHistory(transaction: Transaction, mediaBox: MediaBox, peerId: PeerId) -> Bool {
        var ids: [MessageId] = []
        transaction.withAllMessages(peerId: peerId, { message in
            ids.append(message.id)
            return true
        })
        if self.deleteSecretMessages(transaction: transaction, mediaBox: mediaBox, ids: ids) {
            return true
        }
        _internal_clearHistory(transaction: transaction, mediaBox: mediaBox, peerId: peerId, threadId: nil, namespaces: .all)
        return false
    }

    static func keepsCleared(transaction: Transaction, mediaBox: MediaBox, id: MessageId, updated: StoreMessage) -> Bool {
        let isHistoryCleared = updated.media.contains(where: { media in
            if let action = media as? TelegramMediaAction, case .historyCleared = action.action {
                return true
            }
            return false
        })
        guard isHistoryCleared, let message = transaction.getMessage(id) else {
            return false
        }
        if message.ayuIsDeleted {
            return true
        }
        let retention = self.retain(transaction: transaction, mediaBox: mediaBox, ids: [id])
        guard !retention.retained.isEmpty else {
            return false
        }
        _internal_deleteMessages(transaction: transaction, mediaBox: mediaBox, ids: [id])
        retention.restore(transaction: transaction)
        return true
    }

    static func isKept(transaction: Transaction, id: MessageId) -> Bool {
        return transaction.getMessage(id)?.ayuIsDeleted == true
    }

    private static func retainedMessage(_ message: Message, media: [Media], deletedAt: Int32, isExpired: Bool) -> StoreMessage {
        var attributes = message.attributes.filter { attribute in
            return !(attribute is AutoremoveTimeoutMessageAttribute) && !(attribute is AutoclearTimeoutMessageAttribute)
        }
        attributes.append(AyuDeletedMessageAttribute(date: deletedAt, isExpired: isExpired))
        if message.ayuIsViewOnce || message.containsSecretMedia, !attributes.contains(where: { $0 is MediaSpoilerMessageAttribute }) {
            attributes.append(MediaSpoilerMessageAttribute())
        }
        var flags = StoreMessageFlags(message.flags)
        flags.remove(.TopIndexable)
        flags.remove(.ReactionsArePossible)
        return StoreMessage(
            id: message.id,
            customStableId: message.stableId,
            globallyUniqueId: message.globallyUniqueId,
            groupingKey: message.groupingKey,
            threadId: message.threadId,
            timestamp: message.timestamp,
            flags: flags,
            tags: [],
            globalTags: [],
            localTags: [],
            forwardInfo: message.forwardInfo.map(StoreMessageForwardInfo.init),
            authorId: message.author?.id,
            text: message.text,
            attributes: attributes,
            media: media
        )
    }

    private static func isEligible(message: Message, transaction: Transaction) -> Bool {
        if message.id.peerId.namespace == Namespaces.Peer.SecretChat {
            guard message.id.namespace == Namespaces.Message.SecretIncoming || message.id.namespace == Namespaces.Message.Local else {
                return false
            }
        } else if message.id.namespace != Namespaces.Message.Cloud {
            return false
        }
        if message.media.contains(where: { $0 is TelegramMediaAction }) {
            return false
        }
        if !AyuSettings.shared.saveInBots && (self.isBot(transaction.getPeer(message.id.peerId)) || self.isBot(message.author)) {
            return false
        }
        return true
    }

    private static func isBot(_ peer: Peer?) -> Bool {
        return (peer as? TelegramUser)?.botInfo != nil
    }

    private static func size(of media: Media, mediaBox: MediaBox) -> Int64 {
        if let file = media as? TelegramMediaFile {
            if let size = file.size {
                return size
            }
            return self.completedSize(file.resource, mediaBox: mediaBox)
        }
        if let image = media as? TelegramMediaImage {
            return image.representations.reduce(Int64(0)) { result, representation in
                return max(result, self.completedSize(representation.resource, mediaBox: mediaBox))
            }
        }
        return 0
    }

    private static func completedSize(_ resource: MediaResource, mediaBox: MediaBox) -> Int64 {
        guard let path = mediaBox.completedResourcePath(resource) else {
            return 0
        }
        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        return (attributes?[.size] as? NSNumber)?.int64Value ?? 0
    }
}
