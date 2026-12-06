import Foundation
import UserNotifications
import MuslimSalatKit

/// What the app runs against: the real world, or (in debug builds) fixed sample data for tests and screenshots.
struct AppEnvironment {
    var store: SharedStore
    var client: APIClient
    var installedVersion = Config.version
    var clockOffset: TimeInterval = 0
    var isDemo = false
    var demoPermission: UNAuthorizationStatus?
    var deviceTimeZone: String { TimeZone.current.identifier }

    static var live: AppEnvironment {
        AppEnvironment(store: .standard(), client: APIClient(base: Config.apiBase, key: Config.apiKey))
    }

    static var current: AppEnvironment {
        #if DEBUG
        let values = ProcessInfo.processInfo.environment
        if let scene = values["MS_DEMO"] { return Demo.environment(scene: scene, values: values) }
        if let text = values["MS_NOW"], let date = ISO8601DateFormatter().date(from: text) {
            // Real data, fixed clock: for screenshots.
            var live = AppEnvironment.live
            live.clockOffset = date.timeIntervalSinceNow
            return live
        }
        #endif
        return .live
    }
}
