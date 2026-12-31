import Foundation
import Postbox
import SwiftSignalKit
import AyuHistory

public struct AyuKeptMessages {
    /// From the oldest to the newest.
    public let messages: [Message]
    public let hasEarlier: Bool
    /// How many match in all, counted only for a search.
    public let totalCount: Int
}

public extension TelegramEngine.Messages {
    /// How many messages of each category can be opened, in one chat or in all of them.
    func ayuKeptCounts(peerId: EnginePeer.Id?) -> Signal<[AyuKeptCategory: Int], NoError> {
        let postbox = self.account.postbox
        return ayuKeptChanges(mediaBox: postbox.mediaBox)
        |> mapToSignal { _ -> Signal<[AyuKeptCategory: Int], NoError> in
            return ayuKeptIndex(mediaBox: postbox.mediaBox, peerId: peerId)
            |> mapToSignal { records in
                return postbox.transaction { transaction -> [AyuKeptCategory: Int] in
                    var ids: [AyuKeptCategory: Set<MessageId>] = [:]
                    for record in records {
                        let id = record.ayuMessageId
                        guard let message = transaction.getMessage(id) else {
                            continue
                        }
                        for category in AyuKeptCategory.allCases where record.ayuBelongs(to: category, message: message) {
                            ids[category, default: Set()].insert(id)
                        }
                    }
                    return ids.mapValues(\.count)
                }
            }
        }
        |> distinctUntilChanged
    }

    /// Who wrote the messages of a category, from the one with the most messages, in one chat or in all of them.
    func ayuKeptSenders(peerId: EnginePeer.Id?, category: AyuKeptCategory) -> Signal<[EnginePeer], NoError> {
        let postbox = self.account.postbox
        return ayuKeptIndex(mediaBox: postbox.mediaBox, peerId: peerId)
        |> mapToSignal { records in
            return postbox.transaction { transaction -> [EnginePeer] in
                var seen = Set<MessageId>()
                var senders: [PeerId: (peer: Peer, count: Int)] = [:]
                for record in records {
                    let id = record.ayuMessageId
                    guard !seen.contains(id), let message = transaction.getMessage(id), record.ayuBelongs(to: category, message: message) else {
                        continue
                    }
                    seen.insert(id)
                    if let sender = message.ayuSender {
                        senders[sender.id] = (sender, (senders[sender.id]?.count ?? 0) + 1)
                    }
                }
                return senders.values.sorted(by: { lhs, rhs in
                    return lhs.count != rhs.count ? lhs.count > rhs.count : lhs.peer.id < rhs.peer.id
                }).map { EnginePeer($0.peer) }
            }
        }
    }

    /// The newest `limit` messages of a category that match the query and the sender, in one chat or in all of them.
    func ayuKeptMessages(peerId: EnginePeer.Id?, category: AyuKeptCategory, query: String = "", senderId: EnginePeer.Id? = nil, limit: Int) -> Signal<AyuKeptMessages, NoError> {
        let postbox = self.account.postbox
        let words = query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        return ayuKeptChanges(mediaBox: postbox.mediaBox)
        |> mapToSignal { _ -> Signal<AyuKeptMessages, NoError> in
            return ayuKeptIndex(mediaBox: postbox.mediaBox, peerId: peerId)
            |> mapToSignal { records in
                return postbox.transaction { transaction -> AyuKeptMessages in
                    var seen = Set<MessageId>()
                    var messages: [Message] = []
                    for record in records.sorted(by: { $0.sentAt > $1.sentAt }) {
                        let id = record.ayuMessageId
                        guard !seen.contains(id), let message = transaction.getMessage(id), record.ayuBelongs(to: category, message: message), senderId == nil || message.ayuSender?.id == senderId, record.ayuMatches(words: words, message: message) else {
                            continue
                        }
                        seen.insert(id)
                        if messages.count < limit {
                            messages.append(message)
                        } else if words.isEmpty && senderId == nil {
                            break
                        }
                    }
                    return AyuKeptMessages(messages: messages.sorted(by: { $0.index < $1.index }), hasEarlier: seen.count > messages.count, totalCount: seen.count)
                }
            }
        }
    }
}

private extension Message {
    var ayuSender: Peer? {
        return self.author ?? self.peers[self.id.peerId]
    }
}

extension AyuHistoryRecord {
    var ayuMessageId: MessageId {
        return MessageId(peerId: PeerId(self.peerId), namespace: self.messageNamespace ?? Namespaces.Message.Cloud, id: self.messageId)
    }
}

private extension AyuHistoryRecord {
    func ayuBelongs(to category: AyuKeptCategory, message: Message) -> Bool {
        switch category {
        case .messages:
            return self.kind == .deleted
        case .media:
            return self.kind == .deleted && message.media.contains(where: ayuIsKeptMedia)
        case .disappearing:
            return self.kind == .expired
        case .edits:
            return self.kind == .edited
        }
    }

    /// Every word must be in the text, in one of its edited versions, or in the name of an attached file.
    func ayuMatches(words: [String], message: Message) -> Bool {
        guard !words.isEmpty else {
            return true
        }
        var texts = [message.text, self.text]
        if let replacementText = self.replacementText {
            texts.append(replacementText)
        }
        for case let file as TelegramMediaFile in message.media {
            for attribute in file.attributes {
                switch attribute {
                case let .FileName(fileName):
                    texts.append(fileName)
                case let .Audio(_, _, title, performer, _):
                    texts.append(contentsOf: [title, performer].compactMap { $0 })
                default:
                    break
                }
            }
        }
        return words.allSatisfy { word in
            return texts.contains(where: { $0.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) != nil })
        }
    }
}

private func ayuKeptIndex(mediaBox: MediaBox, peerId: PeerId?) -> Signal<[AyuHistoryRecord], NoError> {
    let store = AyuHistoryStore.store(mediaBoxBasePath: mediaBox.basePath)
    return Signal { subscriber in
        store.loadRecords(peerId: peerId?.toInt64(), completion: { records in
            subscriber.putNext(records)
            subscriber.putCompletion()
        })
        return EmptyDisposable
    }
}
