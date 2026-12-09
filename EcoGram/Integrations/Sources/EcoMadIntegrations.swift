import Foundation
import UIKit
import Security
import SwiftSignalKit
import TelegramCore
import EcoPreferences

/// An account someone linked to their Telegram profile in MadGram (mad.tg): Steam, GitHub, Spotify, a domain and so on.
public struct EcoMadAccount: Equatable {
    public let id: String
    public let platform: String
    public let platformName: String
    public let title: String
    public let url: URL?
    public let iconUrl: URL?
}

/// Reads the accounts people linked in MadGram from its server, b.mad.tg, with MadGram's author's consent.
///
/// The server answers people signed in to it, and signing in is Telegram's own web app sign-in: the app opens
/// MadGram's bot (@maddtgbot) web app without showing it, and trades the signed launch data Telegram hands it for a
/// token. Nothing else about the account is sent. The token is kept in the keychain per account.
///
/// Profiles are cached for ten minutes (two after a failure), as MadGram does; every change posts `didUpdate`.
public final class EcoMadIntegrations {
    public static let shared = EcoMadIntegrations()
    public static let didUpdate = Notification.Name("ecogram.madIntegrationsDidUpdate")

    private static let baseUrl = URL(string: "https://b.mad.tg")!
    private static let botUsername = "maddtgbot"
    private static let webAppUrl = "https://b.mad.tg/tg/"
    private static let lifetime: Double = 600.0
    private static let failureLifetime: Double = 120.0
    private static let authRetry: Double = 300.0

    private struct Key: Hashable {
        let account: Int64
        let peer: Int64
    }

    private struct Entry {
        let accounts: [EcoMadAccount]?
        let fetchedAt: Double
    }

    private let queue = Queue(name: "ecogram.madIntegrations")
    private let lock = NSLock()
    private var entries: [Key: Entry] = [:]
    private var loading = Set<Key>()
    private var tokens: [Int64: String] = [:]
    private var authWaiters: [Int64: [(String?) -> Void]] = [:]
    private var authFailedAt: [Int64: Double] = [:]
    private var icons: [URL: UIImage] = [:]
    private var iconsLoading = Set<URL>()
    private let disposables = DisposableSet()
    private let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20.0
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    private init() {
    }

    // MARK: Reading

    /// The accounts `peerId` linked, visible ones in their order; nil while unknown (nothing shown then). Starts a load
    /// when there is nothing cached or the cache is old. Main thread.
    public func accounts(engine: TelegramEngine, accountPeerId: EnginePeer.Id, peerId: EnginePeer.Id) -> [EcoMadAccount]? {
        guard EcoPreferences.shared.madIntegrations, peerId.namespace == Namespaces.Peer.CloudUser else {
            return nil
        }
        let key = Key(account: accountPeerId.toInt64(), peer: peerId.id._internalGetInt64Value())
        let now = CFAbsoluteTimeGetCurrent()
        self.lock.lock()
        let entry = self.entries[key]
        var start = false
        if !self.loading.contains(key) {
            if let entry {
                let lifetime = entry.accounts == nil ? EcoMadIntegrations.failureLifetime : EcoMadIntegrations.lifetime
                start = now - entry.fetchedAt > lifetime
            } else {
                start = true
            }
            if start {
                self.loading.insert(key)
            }
        }
        self.lock.unlock()
        if start {
            self.load(key: key, engine: engine, accountPeerId: accountPeerId)
        }
        return entry?.accounts
    }

    /// A platform's logo at `side` points, or nil until it is loaded (which posts `didUpdate`).
    public func icon(_ account: EcoMadAccount, side: CGFloat) -> UIImage? {
        guard let url = account.iconUrl else {
            return nil
        }
        self.lock.lock()
        if let image = self.icons[url] {
            self.lock.unlock()
            return image
        }
        if self.iconsLoading.contains(url) {
            self.lock.unlock()
            return nil
        }
        self.iconsLoading.insert(url)
        self.lock.unlock()
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        URLSession.shared.dataTask(with: request, completionHandler: { [weak self] data, response, _ in
            guard let self else {
                return
            }
            var image: UIImage?
            if let data, data.count < 512 * 1024, (response as? HTTPURLResponse)?.statusCode == 200, let source = UIImage(data: data) {
                image = EcoMadIntegrations.render(source, side: side)
            }
            self.lock.lock()
            if let image {
                self.icons[url] = image
            }
            self.lock.unlock()
            // A failed logo is not asked again until the app restarts; the row shows without one meanwhile.
            if image != nil {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: EcoMadIntegrations.didUpdate, object: nil)
                }
            }
        }).resume()
        return nil
    }

    private static func render(_ source: UIImage, side: CGFloat) -> UIImage {
        let size = CGSize(width: side, height: side)
        let format = UIGraphicsImageRendererFormat()
        // Drawn off the main thread, where UIScreen is not to be asked; 3x is sharp on every screen.
        format.scale = 3.0
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let path = UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: side * 0.22)
            path.addClip()
            let aspect = source.size.width / max(1.0, source.size.height)
            var rect = CGRect(origin: .zero, size: size)
            if aspect > 1.0 {
                rect.size.height = side / aspect
                rect.origin.y = (side - rect.height) / 2.0
            } else if aspect < 1.0 {
                rect.size.width = side * aspect
                rect.origin.x = (side - rect.width) / 2.0
            }
            source.draw(in: rect)
        }
    }

    // MARK: Loading

    private func finish(_ key: Key, accounts: [EcoMadAccount]?) {
        self.lock.lock()
        self.loading.remove(key)
        let previous = self.entries[key]
        if accounts == nil, let previousAccounts = previous?.accounts {
            // A failed refresh keeps what was known, and tries again after the failure lifetime.
            self.entries[key] = Entry(accounts: previousAccounts, fetchedAt: CFAbsoluteTimeGetCurrent() - EcoMadIntegrations.lifetime + EcoMadIntegrations.failureLifetime)
        } else {
            self.entries[key] = Entry(accounts: accounts, fetchedAt: CFAbsoluteTimeGetCurrent())
        }
        let changed = previous?.accounts != self.entries[key]?.accounts
        self.lock.unlock()
        if changed {
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: EcoMadIntegrations.didUpdate, object: nil)
            }
        }
    }

    private func load(key: Key, engine: TelegramEngine, accountPeerId: EnginePeer.Id) {
        self.withToken(engine: engine, account: key.account, renew: false, completion: { [weak self] token in
            guard let self else {
                return
            }
            guard let token else {
                self.finish(key, accounts: nil)
                return
            }
            self.requestProfile(userId: key.peer, token: token, completion: { status, data in
                if status == 401 {
                    self.forgetToken(account: key.account, token: token)
                    self.withToken(engine: engine, account: key.account, renew: true, completion: { token in
                        guard let token else {
                            self.finish(key, accounts: nil)
                            return
                        }
                        self.requestProfile(userId: key.peer, token: token, completion: { status, data in
                            self.finish(key, accounts: EcoMadIntegrations.parse(status: status, data: data))
                        })
                    })
                } else {
                    self.finish(key, accounts: EcoMadIntegrations.parse(status: status, data: data))
                }
            })
        })
    }

    private func requestProfile(userId: Int64, token: String, completion: @escaping (Int, Data?) -> Void) {
        var request = URLRequest(url: EcoMadIntegrations.baseUrl.appendingPathComponent("api/v1/profiles/\(userId)"))
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        self.session.dataTask(with: request, completionHandler: { data, response, _ in
            completion((response as? HTTPURLResponse)?.statusCode ?? 0, data)
        }).resume()
    }

    /// The profile's visible accounts; an empty list for no profile (404); nil for a failure.
    static func parse(status: Int, data: Data?) -> [EcoMadAccount]? {
        if status == 404 {
            return []
        }
        guard (200 ..< 300).contains(status), let data, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        guard let rawAccounts = object["accounts"] as? [Any] else {
            return []
        }
        var accounts: [(position: Int, index: Int, account: EcoMadAccount)] = []
        for (index, raw) in rawAccounts.enumerated() {
            guard let item = raw as? [String: Any], let account = self.account(item), self.bool(item["visible"]) ?? true else {
                continue
            }
            accounts.append(((item["position"] as? NSNumber)?.intValue ?? index, index, account))
        }
        return accounts.sorted(by: { $0.position != $1.position ? $0.position < $1.position : $0.index < $1.index }).map { $0.account }
    }

    private static func account(_ item: [String: Any]) -> EcoMadAccount? {
        let id: String
        if let value = item["id"] as? String {
            id = value
        } else if let value = item["id"] as? NSNumber {
            id = value.stringValue
        } else {
            return nil
        }
        guard let platform = item["platform"] as? String, !platform.isEmpty else {
            return nil
        }
        let handle = (item["handle"] as? String) ?? ""
        let displayName = (item["displayName"] as? String) ?? (item["display_name"] as? String) ?? ""
        let platformName = (item["platformName"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? self.platformName(platform)
        var url: URL?
        if let value = item["url"] as? String, value.lowercased().hasPrefix("https://") || value.lowercased().hasPrefix("http://") {
            url = URL(string: value)
        }
        var iconUrl: URL?
        if platform == "domain" {
            // A website's own icon would come from a third party; a domain row goes without one.
            iconUrl = nil
        } else if let value = item["platformIcon"] as? String, value.lowercased().hasPrefix("https://") {
            iconUrl = URL(string: value)
        } else {
            iconUrl = URL(string: "https://b.mad.tg/api/v1/platforms/\(platform.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? platform)/icon.png")
        }
        // The name the person chose to show: their display name when they picked it, otherwise the handle.
        let title: String
        if (item["label"] as? String) == "name", !displayName.isEmpty {
            title = displayName
        } else if !handle.isEmpty {
            title = handle
        } else if !displayName.isEmpty {
            title = displayName
        } else {
            title = platformName
        }
        return EcoMadAccount(id: id, platform: platform, platformName: platformName, title: title, url: url, iconUrl: iconUrl)
    }

    private static func platformName(_ id: String) -> String {
        switch id {
        case "steam":
            return "Steam"
        case "twitch":
            return "Twitch"
        case "spotify":
            return "Spotify"
        case "soundcloud":
            return "SoundCloud"
        case "lastfm":
            return "Last.fm"
        case "github":
            return "GitHub"
        case "gitlab":
            return "GitLab"
        case "discord":
            return "Discord"
        case "reddit":
            return "Reddit"
        case "domain":
            return "Website"
        default:
            return id.prefix(1).uppercased() + id.dropFirst()
        }
    }

    private static func bool(_ value: Any?) -> Bool? {
        if let value = value as? Bool {
            return value
        }
        if let value = value as? NSNumber {
            return value.intValue != 0
        }
        return nil
    }

    // MARK: Signing in

    private func forgetToken(account: Int64, token: String) {
        self.lock.lock()
        if self.tokens[account] == token {
            self.tokens[account] = nil
        }
        self.lock.unlock()
        EcoMadKeychain.store(account: "\(account)", token: nil)
    }

    /// The account's token, signing in once when there is none; concurrent callers share one sign-in. A failed sign-in
    /// is not tried again for five minutes.
    private func withToken(engine: TelegramEngine, account: Int64, renew: Bool, completion: @escaping (String?) -> Void) {
        self.lock.lock()
        if !renew {
            if let token = self.tokens[account] {
                self.lock.unlock()
                completion(token)
                return
            }
            if let token = EcoMadKeychain.load(account: "\(account)") {
                self.tokens[account] = token
                self.lock.unlock()
                completion(token)
                return
            }
        }
        if let failedAt = self.authFailedAt[account], CFAbsoluteTimeGetCurrent() - failedAt < EcoMadIntegrations.authRetry {
            self.lock.unlock()
            completion(nil)
            return
        }
        if self.authWaiters[account] != nil {
            self.authWaiters[account]?.append(completion)
            self.lock.unlock()
            return
        }
        self.authWaiters[account] = [completion]
        self.lock.unlock()

        self.signIn(engine: engine, completion: { [weak self] token in
            guard let self else {
                return
            }
            self.lock.lock()
            let waiters = self.authWaiters.removeValue(forKey: account) ?? []
            if let token {
                self.tokens[account] = token
                self.authFailedAt[account] = nil
            } else {
                self.authFailedAt[account] = CFAbsoluteTimeGetCurrent()
            }
            self.lock.unlock()
            if let token {
                EcoMadKeychain.store(account: "\(account)", token: token)
            }
            for waiter in waiters {
                waiter(token)
            }
        })
    }

    private func signIn(engine: TelegramEngine, completion: @escaping (String?) -> Void) {
        let initData: Signal<String?, NoError> = engine.peers.resolvePeerByName(name: EcoMadIntegrations.botUsername, referrer: nil)
        |> mapToSignal { result -> Signal<EnginePeer?, NoError> in
            if case let .result(peer) = result {
                return .single(peer)
            }
            return .complete()
        }
        |> take(1)
        |> mapToSignal { peer -> Signal<String?, NoError> in
            guard let peer, case let .user(user) = peer, user.botInfo != nil else {
                return .single(nil)
            }
            let simple = engine.messages.requestSimpleWebView(botId: peer.id, url: EcoMadIntegrations.webAppUrl, source: .generic, themeParams: nil)
            |> map { result -> String? in
                return EcoMadIntegrations.initData(fromWebAppUrl: result.url)
            }
            |> `catch` { _ -> Signal<String?, NoError> in
                return .single(nil)
            }
            let main = engine.messages.requestMainWebView(peerId: peer.id, botId: peer.id, source: .generic, themeParams: nil, compact: false, fullscreen: false)
            |> map { result -> String? in
                return EcoMadIntegrations.initData(fromWebAppUrl: result.url)
            }
            |> `catch` { _ -> Signal<String?, NoError> in
                return .single(nil)
            }
            return simple
            |> take(1)
            |> mapToSignal { initData -> Signal<String?, NoError> in
                if let initData {
                    return .single(initData)
                }
                return main |> take(1)
            }
        }
        |> timeout(30.0, queue: self.queue, alternate: .single(nil))

        // Exactly one answer, also when the bot cannot be resolved and the signal ends without a value.
        var answered = false
        self.disposables.add((initData
        |> take(1)
        |> deliverOn(self.queue)).start(next: { [weak self] initData in
            answered = true
            guard let self, let initData else {
                completion(nil)
                return
            }
            self.exchange(initData: initData, completion: completion)
        }, completed: {
            if !answered {
                answered = true
                completion(nil)
            }
        }))
    }

    private func exchange(initData: String, completion: @escaping (String?) -> Void) {
        var request = URLRequest(url: EcoMadIntegrations.baseUrl.appendingPathComponent("api/v1/auth/telegram"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["initData": initData], options: [])
        self.session.dataTask(with: request, completionHandler: { data, response, _ in
            guard let status = (response as? HTTPURLResponse)?.statusCode, (200 ..< 300).contains(status), let data, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let token = object["token"] as? String, !token.isEmpty else {
                completion(nil)
                return
            }
            completion(token)
        }).resume()
    }

    static func initData(fromWebAppUrl string: String) -> String? {
        guard let hashIndex = string.firstIndex(of: "#") else {
            return nil
        }
        for pair in string[string.index(after: hashIndex)...].split(separator: "&", omittingEmptySubsequences: true) {
            guard let equalIndex = pair.firstIndex(of: "="), pair[pair.startIndex ..< equalIndex] == "tgWebAppData" else {
                continue
            }
            guard let value = String(pair[pair.index(after: equalIndex)...]).removingPercentEncoding, !value.isEmpty else {
                return nil
            }
            return value
        }
        return nil
    }
}

private enum EcoMadKeychain {
    private static let service = "ecogram.madIntegrations"

    static func load(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: self.service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    static func store(account: String, token: String?) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: self.service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        guard let token, let data = token.data(using: .utf8) else {
            return
        }
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(attributes as CFDictionary, nil)
    }
}
