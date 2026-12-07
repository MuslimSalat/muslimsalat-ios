import Foundation

/// A place with the user's own choices. Method and Asr are sent only when chosen.
public struct TimesRequest: Codable, Equatable, Sendable {
    public var place: String
    public var methodID: String?
    public var asr: AsrChoice

    public init(place: String, methodID: String? = nil, asr: AsrChoice = .automatic) {
        self.place = place
        self.methodID = methodID
        self.asr = asr
    }

    public enum Span: Equatable, Sendable {
        /// The whole month that contains the day.
        case month(LocalDay)
        case ramadan
    }

    /// The place as it goes in a URL path: a city name or "lat,lon" (commas stay, spaces become %20).
    public var pathPlace: String {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/?#%;")
        return place.trimmingCharacters(in: .whitespacesAndNewlines)
            .addingPercentEncoding(withAllowedCharacters: allowed) ?? place
    }

    public func url(_ span: Span, base: URL) -> URL {
        let encoded = pathPlace
        var root = base.absoluteString
        if root.hasSuffix("/") { root.removeLast() }
        let file: String
        var query = [URLQueryItem(name: "ramadan", value: "1")]
        switch span {
        case .month(let day):
            file = "monthly.json"
            // The server starts the list at the date given, so ask from the 1st.
            query.append(URLQueryItem(name: "date", value: day.firstOfMonth.description))
        case .ramadan:
            file = "ramadan.json"
        }
        if let methodID { query.append(URLQueryItem(name: "method", value: methodID)) }
        if let value = asr.queryValue { query.append(URLQueryItem(name: "asr", value: value)) }
        var components = URLComponents(string: "\(root)/\(encoded)/\(file)")!
        components.queryItems = query
        return components.url!
    }
}

/// How the app talks to the network; replaced in tests.
public protocol Fetching: Sendable {
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public struct URLSessionFetcher: Fetching {
    public init() {}
    public func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.badResponse }
        return (data, http)
    }
}

public struct APIClient: Sendable {
    public let base: URL
    private let key: String
    private let fetcher: Fetching

    public init(base: URL, key: String, fetcher: Fetching = URLSessionFetcher()) {
        self.base = base
        self.key = key
        self.fetcher = fetcher
    }

    public func times(_ request: TimesRequest, span: TimesRequest.Span) async throws -> TimesResponse {
        try TimesResponse.decode(try await get(request.url(span, base: base), keyed: true))
    }

    public func methods() async throws -> [CalculationMethod] {
        let data = try await get(base.appendingPathComponent("api/methods.json"), keyed: false)
        return try JSONDecoder().decode([CalculationMethod].self, from: data)
    }

    public struct ManifestAnswer: Sendable {
        /// nil when the server says nothing changed.
        public let data: Data?
        public let etag: String?
    }

    /// /api/apps.json needs no key.
    public func manifest(etag: String?) async throws -> ManifestAnswer {
        var request = URLRequest(url: base.appendingPathComponent("api/apps.json"), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        if let etag { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        let (data, response) = try await fetcher.data(for: request)
        switch response.statusCode {
        case 304: return ManifestAnswer(data: nil, etag: etag)
        case 200: return ManifestAnswer(data: data, etag: response.value(forHTTPHeaderField: "ETag"))
        default: throw APIError.http(response.statusCode)
        }
    }

    private func get(_ url: URL, keyed: Bool) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 25)
        if keyed { request.setValue(key, forHTTPHeaderField: "X-API-Key") }
        let (data, response) = try await fetcher.data(for: request)
        guard response.statusCode == 200 else { throw APIError.http(response.statusCode) }
        return data
    }
}
