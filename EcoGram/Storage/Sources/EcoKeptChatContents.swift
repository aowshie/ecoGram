import Foundation
import EcoChatContents
import SwiftSignalKit
import TelegramCore
import AccountContext

private let ecoKeptPageSize = 200

/// What ecoGram saved, as the contents of an ordinary chat screen.
public final class EcoKeptChatContents: ChatCustomContentsProtocol, EcoChatContents {
    public typealias SearchResultsUpdated = (_ indices: [EngineMessage.Index], _ totalCount: Int32) -> Void

    private final class Impl {
        private let queue: Queue
        private let context: AccountContext
        private let peerId: EnginePeer.Id?
        private let category: AyuKeptCategory
        private var limit = ecoKeptPageSize
        private var query = ""
        private var senderId: EnginePeer.Id?
        private var searchResultsUpdated: SearchResultsUpdated?
        private let disposable = MetaDisposable()

        private(set) var currentView: EngineRawMessageHistoryView?
        let stream = ValuePipe<(EngineRawMessageHistoryView, EngineViewUpdateType)>()

        init(queue: Queue, context: AccountContext, peerId: EnginePeer.Id?, category: AyuKeptCategory) {
            self.queue = queue
            self.context = context
            self.peerId = peerId
            self.category = category
            self.load(updateType: .Initial, delay: 0.0)
        }

        deinit {
            self.disposable.dispose()
        }

        private func load(updateType: EngineViewUpdateType, delay loadDelay: Double) {
            var updateType = updateType
            let isSearch = !self.query.isEmpty || self.senderId != nil
            let kept = self.context.engine.messages.ayuKeptMessages(peerId: self.peerId, category: self.category, query: self.query, senderId: self.senderId, limit: self.limit)
            self.disposable.set(((loadDelay == 0.0 ? kept : kept |> delay(loadDelay, queue: self.queue))
            |> deliverOn(self.queue)).startStrict(next: { [weak self] kept in
                guard let self else {
                    return
                }
                let entries = kept.messages.map { message in
                    return EngineRawMessageHistoryEntry(message: message, isRead: false, location: nil, monthLocation: nil, attributes: EngineRawMutableMessageHistoryEntryAttributes(authorIsContact: false))
                }
                let view = EngineRawMessageHistoryView(tag: nil, namespaces: .just(Set([Namespaces.Message.Cloud, Namespaces.Message.Local, Namespaces.Message.SecretIncoming])), entries: entries, holeEarlier: kept.hasEarlier, holeLater: false, isLoading: false)
                self.currentView = view
                self.stream.putNext((view, updateType))
                updateType = .Generic

                if isSearch, let searchResultsUpdated = self.searchResultsUpdated {
                    let indices = kept.messages.map(\.index)
                    Queue.mainQueue().async {
                        searchResultsUpdated(indices, Int32(clamping: kept.totalCount))
                    }
                }
            }))
        }

        func search(query: String, senderId: EnginePeer.Id?, resultsUpdated: @escaping SearchResultsUpdated) {
            self.query = query
            self.senderId = senderId
            self.searchResultsUpdated = resultsUpdated
            self.limit = ecoKeptPageSize
            self.load(updateType: .Initial, delay: query.isEmpty ? 0.0 : 0.2)
        }

        func loadMore() {
            guard let currentView = self.currentView, currentView.holeEarlier, currentView.entries.count >= self.limit else {
                return
            }
            self.limit += ecoKeptPageSize
            self.load(updateType: .FillHole, delay: 0.0)
        }
    }

    public let kind: ChatCustomContentsKind = .hashTagSearch(publicPosts: false)
    public let title: String
    public let subtitle: String?

    public var historyView: Signal<(EngineRawMessageHistoryView, EngineViewUpdateType), NoError> {
        return self.impl.signalWith({ impl, subscriber in
            if let currentView = impl.currentView {
                subscriber.putNext((currentView, .Initial))
            }
            return impl.stream.signal().start(next: subscriber.putNext)
        })
    }

    public var messageLimit: Int? {
        return nil
    }

    public var hashtagSearchResultsUpdate: ((SearchMessagesResult, SearchMessagesState)) -> Void = { _ in }

    private let context: AccountContext
    private let peerId: EnginePeer.Id?
    private let category: AyuKeptCategory
    private let impl: QueueLocalObject<Impl>
    private var query = ""
    private var senderId: EnginePeer.Id?

    public init(context: AccountContext, peerId: EnginePeer.Id?, category: AyuKeptCategory, title: String, subtitle: String?) {
        self.title = title
        self.subtitle = subtitle
        self.context = context
        self.peerId = peerId
        self.category = category
        let queue = Queue()
        self.impl = QueueLocalObject(queue: queue, generate: {
            return Impl(queue: queue, context: context, peerId: peerId, category: category)
        })
    }

    /// In the list over all chats a person's messages are signed too, or it would be unclear whose they are.
    public func ecoShowsSender(isGroupOrChannel: Bool) -> Bool {
        return isGroupOrChannel || self.peerId == nil
    }

    /// Outside of a chat with one person the messages can be narrowed down to one sender.
    public var canSearchSenders: Bool {
        guard let peerId = self.peerId else {
            return true
        }
        return peerId.namespace != Namespaces.Peer.CloudUser && peerId.namespace != Namespaces.Peer.SecretChat
    }

    /// The senders whose name or username matches the query, or all of them when it is empty.
    public func senders(query: String) -> Signal<[EnginePeer], NoError> {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return self.context.engine.messages.ayuKeptSenders(peerId: self.peerId, category: self.category)
        |> map { senders in
            return query.isEmpty ? senders : senders.filter { $0.indexName.matchesByTokens(query) }
        }
    }

    /// Leaves only the messages that match the query and the sender, or all of them without either. Main thread only.
    public func search(query: String, senderId: EnginePeer.Id?, resultsUpdated: @escaping SearchResultsUpdated) {
        guard self.query != query || self.senderId != senderId else {
            return
        }
        self.query = query
        self.senderId = senderId
        self.impl.with { impl in
            impl.search(query: query, senderId: senderId, resultsUpdated: resultsUpdated)
        }
    }

    public func enqueueMessages(messages: [EnqueueMessage]) {
    }

    public func deleteMessages(ids: [EngineMessage.Id]) {
    }

    public func editMessage(id: EngineMessage.Id, text: String, media: RequestEditMessageMedia, entities: TextEntitiesMessageAttribute?, webpagePreviewAttribute: WebpagePreviewMessageAttribute?, disableUrlPreview: Bool) {
    }

    public func quickReplyUpdateShortcut(value: String) {
    }

    public func businessLinkUpdate(message: String, entities: [MessageTextEntity], title: String?) {
    }

    public func loadMore() {
        self.impl.with { impl in
            impl.loadMore()
        }
    }

    public func hashtagSearchUpdate(query: String) {
    }
}
