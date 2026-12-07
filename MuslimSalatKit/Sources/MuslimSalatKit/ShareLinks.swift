import Foundation

/// Links to the website for the place the person chose, to share. WhatsApp and others build a preview from the
/// page's own image. The shapes follow the site's own share links (v5/internal/web/preview.go).
public enum ShareLinks {
    public enum Kind: Equatable, Sendable {
        /// One day: /{place}?d=2026-12-07
        case today
        /// The month: /{place}?d=2026-12-07&view=calendar#month
        case month
        /// The Ramadan calendar: /{place}/ramadan?d=2026-12-07
        case ramadan
    }

    public static let site = URL(string: "https://muslimsalat.com")!

    /// `day` is the local date at the place. Method and Asr are sent only when the person chose them: without
    /// them the site shows the local mosque's timetable, the same as the app does.
    public static func url(_ kind: Kind, request: TimesRequest, day: LocalDay, site: URL = ShareLinks.site) -> URL {
        var root = site.absoluteString
        if root.hasSuffix("/") { root.removeLast() }
        var text = "\(root)/\(request.pathPlace)"
        if kind == .ramadan { text += "/ramadan" }
        text += "?d=\(day.description)"
        if kind == .month { text += "&view=calendar" }
        if let method = request.methodID, !method.isEmpty {
            text += "&method=" + (method.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? method)
        }
        if let asr = request.asr.queryValue { text += "&asr=\(asr)" }
        if kind == .month { text += "#month" }
        return URL(string: text) ?? site
    }
}

extension CharacterSet {
    /// Query values: letters, digits and "-._~" only.
    static let urlQueryValueAllowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
