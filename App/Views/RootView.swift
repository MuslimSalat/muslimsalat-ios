import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    #if DEBUG
    private static let showsGallery = ProcessInfo.processInfo.environment["MS_GALLERY"] != nil
    private typealias Gallery = WidgetGallery
    #else
    private static let showsGallery = false
    private typealias Gallery = EmptyView
    #endif

    var body: some View {
        @Bindable var model = model
        Group {
            if Self.showsGallery {
                Gallery()
            } else if model.settings.onboarded {
                TabView(selection: $model.tab) {
                    TodayView()
                        .tabItem { Label("Today", image: "tab-today") }
                        .tag(AppTab.today)
                    QiblaScreen()
                        .tabItem { Label("Qibla", image: "tab-qibla") }
                        .tag(AppTab.qibla)
                    SettingsView()
                        .tabItem { Label("Settings", image: "tab-settings") }
                        .tag(AppTab.settings)
                }
            } else {
                OnboardingView()
            }
        }
        .tint(Theme.goldText)
        .modifier(AdhanPresenter())
        .onAppear { Appearance.setTheme(model.settings.theme) }
        .onChange(of: model.settings.theme) { _, theme in Appearance.setTheme(theme) }
    }
}

/// Full screen on iPhone, a centred sheet on iPad.
private struct AdhanPresenter: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        let item = Binding(get: { model.adhan }, set: { if $0 == nil { model.stopAdhan() } })
        if UIDevice.current.userInterfaceIdiom == .pad {
            content.sheet(item: item) { AdhanView(session: $0) }
        } else {
            content.fullScreenCover(item: item) { AdhanView(session: $0) }
        }
    }
}
