import SwiftUI
import UserNotifications
import MuslimSalatKit
import MuslimSalatUI

@main
struct MuslimSalatApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var phase
    private let model = AppModel.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .task { model.tips.start() }
                #if GLASSES
                // Meta AI answers a connect request with a link back into the app.
                .onOpenURL { GlassesFeature.coordinator.handle($0) }
                #endif
        }
        .onChange(of: phase, initial: true) { _, phase in
            switch phase {
            case .active: Task { await model.becameActive() }
            case .background: model.enteredBackground()
            default: break
            }
        }
        .backgroundTask(.appRefresh(Config.refreshTask)) {
            await AppModel.shared.backgroundRefresh()
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NotificationScheduler().registerCategories()
        Appearance.apply()
        #if GLASSES
        // Testers' build only (apps/meta-glasses): also runs when the glasses start the app by voice.
        GlassesFeature.start()
        #endif
        // Started by iOS after a move: listen again so the new place reaches us.
        let model = AppModel.shared
        if model.settings.updateWhileTravelling && model.settings.automaticLocation { model.location.setTravelUpdates(true) }
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        let id = notification.request.identifier
        let info = notification.request.content.userInfo
        let playsHere = AppModel.shared.arrivedInForeground(id: id, info: info)
        // The app plays the whole adhan itself, so the notification stays quiet.
        return playsHere ? [.list] : [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let request = response.notification.request
        AppModel.shared.handleNotification(id: request.identifier, action: response.actionIdentifier, info: request.content.userInfo)
    }
}

/// Fraunces titles and gold controls in the system's bars and segments.
enum Appearance {
    static func apply() {
        func serif(_ size: CGFloat) -> UIFont {
            let base = UIFont(name: "Fraunces-Regular", size: size) ?? .systemFont(ofSize: size, weight: .semibold)
            let key = UIFontDescriptor.AttributeName(rawValue: "NSCTFontVariationAttribute")
            let descriptor = base.fontDescriptor.addingAttributes([key: [0x77676874: 600, 0x6F70737A: size]])
            return UIFont(descriptor: descriptor, size: size)
        }
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: serif(32)), .foregroundColor: UIColor(Theme.ink)]
        bar.titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: serif(18)), .foregroundColor: UIColor(Theme.ink)]
        let segments = UISegmentedControl.appearance()
        segments.selectedSegmentTintColor = UIColor(Theme.gold)
        segments.setTitleTextAttributes([.foregroundColor: UIColor(Theme.onGold), .font: UIFont.systemFont(ofSize: 13, weight: .semibold)], for: .selected)
        segments.setTitleTextAttributes([.foregroundColor: UIColor(Theme.ink)], for: .normal)
    }

    static func setTheme(_ choice: ThemeChoice) {
        let style: UIUserInterfaceStyle = switch choice {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
        for scene in UIApplication.shared.connectedScenes {
            (scene as? UIWindowScene)?.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
    }
}
