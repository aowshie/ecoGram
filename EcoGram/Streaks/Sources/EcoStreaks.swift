import Foundation
import SwiftSignalKit
import TelegramCore
import EcoPreferences

/// A private chat's streak as shown after a name.
public struct EcoStreak: Equatable {
    /// Days in a row on which both sides wrote.
    public let count: Int
    /// Today is not yet one of them: unless both write today, the streak ends at midnight. Drawn grey.
    public let isAtRisk: Bool
}

/// A private chat's streak: how many days in a row both sides wrote at least one message, counted back from today
/// (or from yesterday, while today is still open). It is counted from the chat's history on Telegram's servers, so a
/// streak that started before ecoGram was installed shows its real length.
///
/// Counting reads the chat's history with `messages.getHistory` (`TelegramEngine.Messages.ecoHistoryPage`), the
/// request Telegram itself loads chats with, newest first. A day is decided as soon as both sides are seen on it; the
/// next page then starts at that day's beginning (`offset_date`), so a busy day costs one request rather than a page per
/// hundred of its messages. The result is kept on the device with the day it was counted through, and a later count
/// stops where the kept streak begins. Chats whose newest message is older than yesterday have no streak and cost
/// nothing.
public final class EcoStreaks {
    public static let shared = EcoStreaks()
    public static let didUpdate = Notification.Name("ecogram.streaksDidUpdate")

    private static let pageSize: Int32 = 100
    private static let maxRequestsPerChat = 400
    private static let maxDays = 3650
    private static let requestSpacing: Double = 0.25
    private static let failureRetry: Double = 120.0

    private struct Key: Hashable {
        let account: Int64
        let peer: Int64

        var storageKey: String {
            return "\(self.account):\(self.peer)"
        }
    }

    /// `streak` days in a row, the latest of them `anchorDay`, as counted on `throughDay`; `checkedTimestamp` is the
    /// newest chat message that count had seen. No streak is `streak` 0.
    private struct Entry {
        var streak: Int
        var anchorDay: Int
        var throughDay: Int
        var checkedTimestamp: Int32

        var encoded: [Int] {
            return [self.streak, self.anchorDay, self.throughDay, Int(self.checkedTimestamp)]
        }

        init(streak: Int, anchorDay: Int, throughDay: Int, checkedTimestamp: Int32) {
            self.streak = streak
            self.anchorDay = anchorDay
            self.throughDay = throughDay
            self.checkedTimestamp = checkedTimestamp
        }

        init?(_ values: [Int]) {
            guard values.count == 4 else {
                return nil
            }
            self.init(streak: values[0], anchorDay: values[1], throughDay: values[2], checkedTimestamp: Int32(clamping: values[3]))
        }
    }

    private struct Job {
        let key: Key
        let engine: TelegramEngine
        let peerId: EnginePeer.Id
        let lastTimestamp: Int32
    }

    private let lock = NSLock()
    private var entries: [Key: Entry] = [:]
    private var queued = Set<Key>()
    private var failedAt: [Key: Double] = [:]
    private var jobs: [Job] = []
    private var isRunning = false
    private var currentCounter: AnyObject?
    private let defaults = UserDefaults.standard
    private let storageKey = "ecogram.streaks.v3"
    private let queue = Queue(name: "ecogram.streaks")

    private init() {
        // Earlier builds counted with `messages.search`, whose answers could leave a side without days: drop them.
        self.defaults.removeObject(forKey: "ecogram.streaks.v1")
        self.defaults.removeObject(forKey: "ecogram.streaks.v2")
        if let stored = self.defaults.dictionary(forKey: self.storageKey) as? [String: [Int]] {
            for (key, values) in stored {
                let parts = key.split(separator: ":")
                guard parts.count == 2, let account = Int64(parts[0]), let peer = Int64(parts[1]), let entry = Entry(values) else {
                    continue
                }
                self.entries[Key(account: account, peer: peer)] = entry
            }
        }
    }

    // MARK: Storage

    /// The bytes the counted streaks take on disk, as Storage Usage lists them.
    public var storageSize: Int64 {
        guard let stored = self.defaults.object(forKey: self.storageKey), let data = try? PropertyListSerialization.data(fromPropertyList: stored, format: .binary, options: 0) else {
            return 0
        }
        return Int64(data.count)
    }

    /// Forgets every counted streak, from Storage Usage; chats count theirs again as they show.
    public func clearStored() {
        self.lock.lock()
        self.entries.removeAll()
        self.failedAt.removeAll()
        self.lock.unlock()
        self.defaults.removeObject(forKey: self.storageKey)
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: EcoStreaks.didUpdate, object: nil)
        }
    }

    // MARK: Days

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }()

    private static let referenceDay: Date = {
        return EcoStreaks.calendar.startOfDay(for: Date(timeIntervalSince1970: 978307200.0))
    }()

    /// A local calendar day as a number: days since 1 January 2001.
    static func day(_ timestamp: Int32) -> Int {
        let start = self.calendar.startOfDay(for: Date(timeIntervalSince1970: Double(timestamp)))
        return self.calendar.dateComponents([.day], from: self.referenceDay, to: start).day ?? 0
    }

    /// The first second of `day`.
    static func dayStart(_ day: Int) -> Int32 {
        let date = self.calendar.date(byAdding: .day, value: day, to: self.referenceDay) ?? self.referenceDay
        return Int32(clamping: Int64(date.timeIntervalSince1970))
    }

    static var today: Int {
        return self.day(Int32(Date().timeIntervalSince1970))
    }

    // MARK: Reading

    /// The streak to show after a private chat's name, or nil for none (none yet known, or no day in a row). Safe from
    /// any thread. `lastTimestamp` is the chat's newest message, when known: newer than what the last count saw, or a
    /// count from an earlier day, and a recount is queued, which posts `didUpdate` when the streak changes. Without it
    /// (an open chat's title), a chat never counted is counted once.
    public func streak(engine: TelegramEngine, accountPeerId: EnginePeer.Id, peerId: EnginePeer.Id, lastTimestamp: Int32?) -> EcoStreak? {
        guard EcoPreferences.shared.streaks, peerId.namespace == Namespaces.Peer.CloudUser, peerId != accountPeerId else {
            return nil
        }
        let key = Key(account: accountPeerId.toInt64(), peer: peerId.toInt64())
        let today = EcoStreaks.today

        self.lock.lock()
        let entry = self.entries[key]
        self.lock.unlock()

        if let lastTimestamp, EcoStreaks.day(lastTimestamp) >= today - 1 {
            let needsCount: Bool
            if let entry {
                // Settled for today once both wrote today; otherwise a newer message, or a new day, may change it.
                needsCount = entry.anchorDay < today && (lastTimestamp > entry.checkedTimestamp || entry.throughDay < today)
            } else {
                needsCount = true
            }
            if needsCount {
                self.enqueue(Job(key: key, engine: engine, peerId: peerId, lastTimestamp: lastTimestamp))
            }
        } else if lastTimestamp == nil, entry == nil {
            self.enqueue(Job(key: key, engine: engine, peerId: peerId, lastTimestamp: 0))
        }

        guard let entry, entry.streak > 0, entry.anchorDay >= today - 1 else {
            return nil
        }
        return EcoStreak(count: entry.streak, isAtRisk: entry.anchorDay < today)
    }

    // MARK: Counting

    private func enqueue(_ job: Job) {
        self.lock.lock()
        if self.queued.contains(job.key) {
            self.lock.unlock()
            return
        }
        if let failedAt = self.failedAt[job.key], CFAbsoluteTimeGetCurrent() - failedAt < EcoStreaks.failureRetry {
            self.lock.unlock()
            return
        }
        self.queued.insert(job.key)
        self.jobs.append(job)
        let start = !self.isRunning
        self.isRunning = true
        self.lock.unlock()
        if start {
            self.queue.async {
                self.runNext()
            }
        }
    }

    private func runNext() {
        self.lock.lock()
        guard !self.jobs.isEmpty else {
            self.isRunning = false
            self.lock.unlock()
            return
        }
        let job = self.jobs.removeFirst()
        let previous = self.entries[job.key]
        self.lock.unlock()

        let counter = StreakCounter(engine: job.engine, peerId: job.peerId, previous: previous.flatMap { $0.streak > 0 ? (streak: $0.streak, anchorDay: $0.anchorDay) : nil }, queue: self.queue)
        self.currentCounter = counter
        counter.run(completion: { [weak self] result in
            guard let self else {
                return
            }
            self.currentCounter = nil
            self.lock.lock()
            self.queued.remove(job.key)
            var changed = false
            if let result {
                let entry = Entry(streak: result.streak, anchorDay: result.anchorDay, throughDay: result.throughDay, checkedTimestamp: max(job.lastTimestamp, previous?.checkedTimestamp ?? 0))
                changed = previous?.streak != entry.streak || previous?.anchorDay != entry.anchorDay
                self.entries[job.key] = entry
                self.failedAt[job.key] = nil
            } else {
                self.failedAt[job.key] = CFAbsoluteTimeGetCurrent()
            }
            let stored = Dictionary(uniqueKeysWithValues: self.entries.map { ($0.key.storageKey, $0.value.encoded) })
            self.lock.unlock()
            self.defaults.set(stored, forKey: self.storageKey)
            if changed {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: EcoStreaks.didUpdate, object: nil)
                }
            }
            self.queue.after(EcoStreaks.requestSpacing, {
                self.runNext()
            })
        })
    }

    fileprivate struct Result {
        let streak: Int
        let anchorDay: Int
        let throughDay: Int
    }

    /// Walks back day by day from today, reading the history as far as each day needs.
    private final class StreakCounter {
        private let engine: TelegramEngine
        private let peerId: EnginePeer.Id
        private let previous: (streak: Int, anchorDay: Int)?
        private let queue: Queue
        private let disposable = MetaDisposable()
        private var requests = 0

        /// Days on which the account wrote, and on which the other side did.
        private var outgoingDays = Set<Int>()
        private var incomingDays = Set<Int>()
        /// The oldest message read so far: everything after it is known.
        private var oldestTimestamp: Int32?
        private var oldestId: Int32?
        private var exhausted = false

        init(engine: TelegramEngine, peerId: EnginePeer.Id, previous: (streak: Int, anchorDay: Int)?, queue: Queue) {
            self.engine = engine
            self.peerId = peerId
            self.previous = previous
            self.queue = queue
        }

        func run(completion: @escaping (Result?) -> Void) {
            let today = EcoStreaks.today
            self.ensureDecided(day: today, completion: { [weak self] ok in
                guard let self else {
                    return
                }
                guard ok else {
                    completion(nil)
                    return
                }
                // While today is open a streak is not lost yet: without both today, it counts back from yesterday.
                let start = self.bothWrote(today) ? today : today - 1
                self.count(from: start, day: start, streak: 0, today: today, completion: completion)
            })
        }

        private func bothWrote(_ day: Int) -> Bool {
            return self.outgoingDays.contains(day) && self.incomingDays.contains(day)
        }

        /// Whether `day` can be told: both are seen on it, or the history is read past its beginning.
        private func isDecided(_ day: Int) -> Bool {
            if self.bothWrote(day) || self.exhausted {
                return true
            }
            if let oldestTimestamp = self.oldestTimestamp {
                return oldestTimestamp < EcoStreaks.dayStart(day)
            }
            return false
        }

        private func count(from start: Int, day: Int, streak: Int, today: Int, completion: @escaping (Result?) -> Void) {
            // The day a kept streak ends on: it goes on from there, without reading what it already counted.
            if let previous = self.previous, day == previous.anchorDay {
                completion(Result(streak: streak + previous.streak, anchorDay: start, throughDay: today))
                return
            }
            if streak >= EcoStreaks.maxDays {
                completion(Result(streak: streak, anchorDay: start, throughDay: today))
                return
            }
            self.ensureDecided(day: day, completion: { [weak self] ok in
                guard let self else {
                    return
                }
                guard ok else {
                    completion(nil)
                    return
                }
                if self.bothWrote(day) {
                    self.count(from: start, day: day - 1, streak: streak + 1, today: today, completion: completion)
                } else {
                    completion(Result(streak: streak, anchorDay: streak > 0 ? start : Int.min / 2, throughDay: today))
                }
            })
        }

        /// Reads pages of history until `day` is decided; false when a request failed or the budget ran out.
        private func ensureDecided(day: Int, completion: @escaping (Bool) -> Void) {
            if self.isDecided(day) {
                completion(true)
                return
            }
            if self.requests >= EcoStreaks.maxRequestsPerChat {
                completion(false)
                return
            }
            self.requests += 1

            let offsetId: Int32
            let offsetDate: Int32
            let nextDayStart = EcoStreaks.dayStart(day + 1)
            if let oldestTimestamp = self.oldestTimestamp, oldestTimestamp >= nextDayStart {
                // Still above `day`: the days in between are decided, so skip straight to the end of `day`.
                offsetId = 0
                offsetDate = nextDayStart
            } else if let oldestId = self.oldestId {
                offsetId = oldestId
                offsetDate = 0
            } else {
                offsetId = 0
                offsetDate = day < EcoStreaks.today ? nextDayStart : 0
            }

            self.disposable.set((self.engine.messages.ecoHistoryPage(peerId: self.peerId, offsetId: offsetId, offsetDate: offsetDate, limit: EcoStreaks.pageSize)
            |> take(1)
            |> deliverOn(self.queue)).start(next: { [weak self] page in
                guard let self else {
                    return
                }
                guard let page else {
                    completion(false)
                    return
                }
                for message in page where !message.isService {
                    if message.isOutgoing {
                        self.outgoingDays.insert(EcoStreaks.day(message.timestamp))
                    } else {
                        self.incomingDays.insert(EcoStreaks.day(message.timestamp))
                    }
                }
                if let oldest = page.min(by: { $0.id < $1.id }) {
                    self.oldestId = oldest.id
                    self.oldestTimestamp = min(self.oldestTimestamp ?? Int32.max, page.map { $0.timestamp }.min() ?? oldest.timestamp)
                }
                if Int32(page.count) < EcoStreaks.pageSize {
                    // Nothing older than this page.
                    self.exhausted = true
                }
                self.queue.after(EcoStreaks.requestSpacing, {
                    self.ensureDecided(day: day, completion: completion)
                })
            }))
        }
    }
}
