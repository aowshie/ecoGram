import Foundation
import SwiftSignalKit
import TelegramCore
import EcoPreferences

/// A private chat's streak: how many days in a row both sides wrote at least one message, counted back from today
/// (or from yesterday, while today is still open). It is counted from the chat's whole history on Telegram's
/// servers, so a streak that started before ecoGram was installed shows its real length.
///
/// Counting asks the server, per side, for its latest messages before a date (`messages.search` with `from_id` and
/// `max_date`), so one request covers as many days as a page of that side's messages spans; a streak of n days
/// costs about n / days-per-page requests per side, once. The result is kept on the device with the day it was
/// counted through; later the count only looks at the days after that one. Chats whose last message is older than
/// yesterday have no streak and cost nothing.
public final class EcoStreaks {
    public static let shared = EcoStreaks()
    public static let didUpdate = Notification.Name("ecogram.streaksDidUpdate")

    /// A streak is shown from this many days on, as TikTok's are.
    public static let minimumShown = 3
    private static let pageSize: Int32 = 100
    private static let maxRequestsPerChat = 300
    private static let maxDays = 3650
    private static let requestSpacing: Double = 0.3
    private static let failureRetry: Double = 600.0

    private struct Key: Hashable {
        let account: Int64
        let peer: Int64

        var storageKey: String {
            return "\(self.account):\(self.peer)"
        }
    }

    /// The streak counted through `throughDay` (the last day checked), whose most recent counted day is `anchorDay`.
    /// `checkedTimestamp` is the newest chat message the count has seen, so a chat with nothing new is not asked again.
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
        let accountPeerId: EnginePeer.Id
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
    private let storageKey = "ecogram.streaks.v2"
    private let queue = Queue(name: "ecogram.streaks")

    private init() {
        // v1 counted only the other side's days when a search answer left out the account's own user; drop it.
        self.defaults.removeObject(forKey: "ecogram.streaks.v1")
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

    // MARK: Days

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }()

    private static let referenceDay: Date = {
        return EcoStreaks.calendar.startOfDay(for: Date(timeIntervalSince1970: 978307200.0))
    }()

    static func day(_ timestamp: Int32) -> Int {
        let start = self.calendar.startOfDay(for: Date(timeIntervalSince1970: Double(timestamp)))
        return self.calendar.dateComponents([.day], from: self.referenceDay, to: start).day ?? 0
    }

    static func dayStart(_ day: Int) -> Int32 {
        let date = self.calendar.date(byAdding: .day, value: day, to: self.referenceDay) ?? self.referenceDay
        return Int32(clamping: Int64(date.timeIntervalSince1970))
    }

    static var today: Int {
        return self.day(Int32(Date().timeIntervalSince1970))
    }

    // MARK: Reading

    /// The streak to show after a private chat's name, or nil for none (none yet known, or shorter than
    /// `minimumShown`). Safe from any thread. `lastTimestamp` is the chat's latest message: when it is newer than what
    /// the count has seen, and could still extend the streak, a recount is queued, which posts `didUpdate`.
    public func streak(engine: TelegramEngine, accountPeerId: EnginePeer.Id, peerId: EnginePeer.Id, lastTimestamp: Int32?) -> Int? {
        guard EcoPreferences.shared.streaks, peerId.namespace == Namespaces.Peer.CloudUser, peerId != accountPeerId else {
            return nil
        }
        let key = Key(account: accountPeerId.toInt64(), peer: peerId.toInt64())
        let today = EcoStreaks.today
        let lastDay = lastTimestamp.map(EcoStreaks.day)

        self.lock.lock()
        let entry = self.entries[key]
        self.lock.unlock()

        var needsCount = false
        if let lastTimestamp, let lastDay, lastDay >= today - 1 {
            if let entry {
                // Today is settled once both sides wrote today; otherwise a newer message may complete it.
                needsCount = entry.anchorDay < today && (lastTimestamp > entry.checkedTimestamp || entry.throughDay < today - 1)
            } else {
                needsCount = true
            }
        }
        if needsCount, let lastTimestamp {
            self.enqueue(Job(key: key, engine: engine, accountPeerId: accountPeerId, peerId: peerId, lastTimestamp: lastTimestamp))
        }

        guard let entry, entry.anchorDay >= today - 1, entry.streak >= EcoStreaks.minimumShown else {
            return nil
        }
        return entry.streak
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

        let counter = StreakCounter(engine: job.engine, peerId: job.peerId, accountPeerId: job.accountPeerId, previous: previous.map { (streak: $0.streak, anchorDay: $0.anchorDay, throughDay: $0.throughDay) }, queue: self.queue)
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

    /// Walks back day by day from today, asking each side's message days as it needs them.
    private final class StreakCounter {
        /// One side's known message days: every day from `coveredFromDay` on is known, `days` holds those with messages.
        private final class Side {
            let fromId: EnginePeer.Id
            let outgoing: Bool
            var days = Set<Int>()
            var coveredFromDay: Int = Int.max
            var nextMaxDate: Int32?
            var exhausted = false

            init(fromId: EnginePeer.Id, outgoing: Bool) {
                self.fromId = fromId
                self.outgoing = outgoing
            }
        }

        private let engine: TelegramEngine
        private let peerId: EnginePeer.Id
        private let previous: (streak: Int, anchorDay: Int, throughDay: Int)?
        private let queue: Queue
        private let sides: [Side]
        private var requests = 0
        private let disposable = MetaDisposable()

        init(engine: TelegramEngine, peerId: EnginePeer.Id, accountPeerId: EnginePeer.Id, previous: (streak: Int, anchorDay: Int, throughDay: Int)?, queue: Queue) {
            self.engine = engine
            self.peerId = peerId
            self.previous = previous
            self.queue = queue
            self.sides = [Side(fromId: accountPeerId, outgoing: true), Side(fromId: peerId, outgoing: false)]
        }

        func run(completion: @escaping (Result?) -> Void) {
            let today = EcoStreaks.today
            // Counting from yesterday while today is still open: a streak is not lost until a day passes without both.
            self.ensureKnown(day: today, completion: { [weak self] ok in
                guard let self else {
                    return
                }
                guard ok else {
                    completion(nil)
                    return
                }
                let start = self.bothWrote(today) ? today : today - 1
                self.count(from: start, day: start, streak: 0, today: today, completion: completion)
            })
        }

        private func bothWrote(_ day: Int) -> Bool {
            return self.sides.allSatisfy { $0.days.contains(day) }
        }

        private func count(from start: Int, day: Int, streak: Int, today: Int, completion: @escaping (Result?) -> Void) {
            // A day already counted before: the earlier streak continues from here.
            if let previous = self.previous, day == previous.anchorDay, previous.streak > 0, previous.throughDay >= previous.anchorDay {
                completion(Result(streak: streak + previous.streak, anchorDay: start, throughDay: today))
                return
            }
            if streak >= EcoStreaks.maxDays {
                completion(Result(streak: streak, anchorDay: start, throughDay: today))
                return
            }
            self.ensureKnown(day: day, completion: { [weak self] ok in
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

        /// Loads pages of each side's messages until `day` is known for both.
        private func ensureKnown(day: Int, completion: @escaping (Bool) -> Void) {
            guard let side = self.sides.first(where: { !$0.exhausted && $0.coveredFromDay > day }) else {
                completion(true)
                return
            }
            if self.requests >= EcoStreaks.maxRequestsPerChat {
                completion(false)
                return
            }
            self.requests += 1
            let location: SearchMessagesLocation = .peer(peerId: self.peerId, fromId: side.fromId, tags: nil, reactions: nil, threadId: nil, minDate: nil, maxDate: side.nextMaxDate)
            self.disposable.set((self.engine.messages.searchMessages(location: location, query: "", state: nil, limit: EcoStreaks.pageSize)
            |> take(1)
            |> deliverOn(self.queue)).start(next: { [weak self] result, _ in
                guard let self else {
                    return
                }
                // The side is told by the message's direction, not its author: a search answer need not carry the
                // account's own user, and its messages then have no author.
                let timestamps = result.messages.filter { $0.flags.contains(.Incoming) != side.outgoing }.map { $0.timestamp }
                for timestamp in timestamps {
                    side.days.insert(EcoStreaks.day(timestamp))
                }
                if Int32(result.messages.count) < EcoStreaks.pageSize {
                    // The side's whole history is known.
                    side.exhausted = true
                    side.coveredFromDay = Int.min
                } else if let oldest = result.messages.map({ $0.timestamp }).min() {
                    // Every day after the oldest message's day is known, and that day has a message; the next page
                    // starts before it, so a day with a page of messages or more costs one request, not many.
                    let oldestDay = EcoStreaks.day(oldest)
                    side.coveredFromDay = oldestDay
                    side.nextMaxDate = EcoStreaks.dayStart(oldestDay)
                } else {
                    side.exhausted = true
                    side.coveredFromDay = Int.min
                }
                self.queue.after(EcoStreaks.requestSpacing, {
                    self.ensureKnown(day: day, completion: completion)
                })
            }))
        }
    }
}
