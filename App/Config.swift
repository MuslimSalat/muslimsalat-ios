import Foundation

/// Fixed values of the iPhone and iPad app.
enum Config {
    /// The iOS app's own identification key (SPEC §2). It ships inside the app; it is not a secret.
    static let apiKey = "ms_ios_dbc9a4743119fcefc698716dfcb2d98c"

    static var apiBase: URL {
        #if DEBUG
        // Point a debug build at a local server: MS_BASE_URL=http://localhost:8080
        if let text = ProcessInfo.processInfo.environment["MS_BASE_URL"], let url = URL(string: text) { return url }
        #endif
        return URL(string: "https://muslimsalat.com")!
    }

    static let howWeCalculate = URL(string: "https://muslimsalat.com/how-we-calculate")!
    static let accuracy = URL(string: "https://muslimsalat.com/accuracy")!
    static let website = URL(string: "https://muslimsalat.com")!

    /// SPEC §8.
    static let supportEnabled = true
    static let tipProductIDs = ["com.muslimsalat.app.tip3", "com.muslimsalat.app.tip10", "com.muslimsalat.app.tip25", "com.muslimsalat.app.tip50"]
    static let tipListPrices = ["$2.99", "$9.99", "$24.99", "$49.99"]

    static let refreshTask = "com.muslimsalat.app.refresh"

    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0" }
}
