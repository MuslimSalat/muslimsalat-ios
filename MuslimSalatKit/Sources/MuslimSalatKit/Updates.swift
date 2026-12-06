import Foundation

/// /api/apps.json (SPEC §7).
public struct AppsManifest: Codable, Equatable, Sendable {
    public struct Notice: Codable, Equatable, Sendable {
        public var id: String
        public var text: String
        public var url: String?
    }
    public struct Platform: Codable, Equatable, Sendable {
        public var latest: String?
        public var minimum: String?
        public var store_url: String?
        public var message: String?
    }
    public var data_revision: Int?
    public var data_version: String?
    public var notice: Notice?
    public var platforms: [String: Platform]?
}

public enum AppVersion {
    /// Numeric, part by part: 1.10.0 is newer than 1.9.0; missing parts are zero.
    public static func compare(_ a: String, _ b: String) -> ComparisonResult {
        func parts(_ s: String) -> [Int] { s.split(separator: ".").map { Int($0.prefix { $0.isNumber }) ?? 0 } }
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l < r ? .orderedAscending : .orderedDescending }
        }
        return .orderedSame
    }

    public static func isNewer(_ a: String?, than b: String) -> Bool {
        guard let a, !a.isEmpty else { return false }
        return compare(a, b) == .orderedDescending
    }
}

/// What has been fetched and what the user has already seen.
public struct UpdateMemory: Codable, Equatable, Sendable {
    public var manifest: AppsManifest?
    public var etag: String?
    public var checkedAt: Date?
    public var dismissedVersion: String?
    public var seenNotices: [String] = []

    public init() {}

    /// The server asks for the answer to be reused for an hour.
    public static let freshFor: TimeInterval = 3600

    public func isFresh(at now: Date) -> Bool {
        guard let checkedAt else { return false }
        return now >= checkedAt && now.timeIntervalSince(checkedAt) < Self.freshFor
    }
}

/// At most one banner at a time. None of them ever blocks times or alerts.
public enum UpdateBanner: Equatable, Sendable {
    /// Installed is below the minimum: shown on every launch.
    case required(version: String, message: String)
    /// A newer version: dismissible, once per version.
    case available(version: String, message: String)
    case notice(id: String, text: String, url: URL?)
}

public struct UpdateState: Equatable, Sendable {
    public var banner: UpdateBanner?
    /// Listed under About even after the banner is dismissed.
    public var newVersion: String?
    public var storeURL: URL

    public static let platform = "ios"
    public static let defaultStoreURL = URL(string: "itms-apps://apps.apple.com/search?term=MuslimSalat")!

    public static func evaluate(_ memory: UpdateMemory, installed: String) -> UpdateState {
        var state = UpdateState(banner: nil, newVersion: nil, storeURL: defaultStoreURL)
        guard let manifest = memory.manifest else { return state }
        let mine = manifest.platforms?[platform]
        if let link = mine?.store_url, !link.isEmpty, let url = URL(string: link),
           ["https", "itms-apps"].contains(url.scheme?.lowercased() ?? "") { state.storeURL = url }
        let latest = mine?.latest ?? ""
        if AppVersion.isNewer(latest, than: installed) { state.newVersion = latest }
        let message = mine?.message ?? ""
        if let minimum = mine?.minimum, AppVersion.isNewer(minimum, than: installed) {
            state.banner = .required(version: state.newVersion ?? minimum, message: message)
        } else if let version = state.newVersion, memory.dismissedVersion != version {
            state.banner = .available(version: version, message: message)
        } else if let notice = manifest.notice, !notice.text.isEmpty, !memory.seenNotices.contains(notice.id) {
            let url = notice.url.flatMap { URL(string: $0) }.flatMap { $0.scheme?.lowercased() == "https" ? $0 : nil }
            state.banner = .notice(id: notice.id, text: notice.text, url: url)
        }
        return state
    }
}

public enum UpdateCheck {
    /// Fetches the manifest if the saved answer is older than an hour. A failure changes nothing.
    public static func refresh(_ memory: UpdateMemory, client: APIClient, now: Date) async -> UpdateMemory {
        if memory.isFresh(at: now) { return memory }
        var updated = memory
        do {
            let answer = try await client.manifest(etag: memory.manifest == nil ? nil : memory.etag)
            if let data = answer.data {
                updated.manifest = try JSONDecoder().decode(AppsManifest.self, from: data)
                updated.etag = answer.etag
            }
            updated.checkedAt = now
        } catch {
            return memory
        }
        return updated
    }
}
