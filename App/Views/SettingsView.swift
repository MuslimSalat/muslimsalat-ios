import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

enum SettingsRoute: Hashable {
    case location, method, alerts, prayer(Prayer), ramadan, display, about, support, privacy, credits
    #if GLASSES
    case glasses
    #endif
}

/// Same order on every platform: Location, Method, Asr, Alerts, Ramadan, Display, General (SPEC §4).
struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.settingsPath) {
            List {
                Section {
                    link(.location, RowLabel(title: String(localized: "Location"),
                                             value: model.settings.automaticLocation ? String(localized: "Automatic") : model.placeName,
                                             icon: "mappin.and.ellipse"))
                    link(.method, RowLabel(title: String(localized: "Calculation method"),
                                           subtitle: model.methodName.isEmpty ? nil : String(localized: "Times: \(model.methodName)"),
                                           value: model.settings.methodID == nil ? String(localized: "Automatic") : String(localized: "Chosen")))
                }
                .listRowBackground(Theme.card)
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        RowLabel(title: String(localized: "Asr"), subtitle: asrNote)
                        Picker("Asr", selection: Binding(get: { model.settings.asr }, set: { value in model.change { $0.asr = value } })) {
                            ForEach(AsrChoice.allCases) { Text(Words.asr($0)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("asr")
                    }
                }
                .listRowBackground(Theme.card)
                Section {
                    link(.alerts, RowLabel(title: String(localized: "Alerts"),
                                           value: model.settings.commonMode.map { Words.mode($0) } ?? String(localized: "Mixed"),
                                           icon: "speaker.wave.3"))
                    link(.ramadan, RowLabel(title: String(localized: "Ramadan"),
                                            value: model.settings.suhoorMinutes == 0 ? String(localized: "Suhoor off") : String(localized: "Suhoor \(model.settings.suhoorMinutes) min"),
                                            icon: "moon"))
                    #if GLASSES
                    link(.glasses, RowLabel(title: "Glasses", value: GlassesFeature.rowValue, icon: "eyeglasses"))
                    #endif
                }
                .listRowBackground(Theme.card)
                Section {
                    link(.display, RowLabel(title: String(localized: "Display"), subtitle: String(localized: "12 or 24 hour · theme"), value: theme))
                    link(.display, RowLabel(title: String(localized: "General"), subtitle: String(localized: "Language, Live Activity, about, privacy")))
                } footer: {
                    Text(scheduledNote).accessibilityIdentifier("scheduled-through")
                }
                .listRowBackground(Theme.card)
            }
            .themedList()
            .readableWidth(700)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationDestination(for: SettingsRoute.self) { route in
                destination(route)
                    .readableWidth(700)
                    .background(Theme.background.ignoresSafeArea())
            }
        }
    }

    @ViewBuilder
    private func destination(_ route: SettingsRoute) -> some View {
        switch route {
        case .location: LocationView()
        case .method: MethodView()
        case .alerts: AlertsView()
        case .prayer(let prayer): PrayerAlertView(prayer: prayer)
        case .ramadan: RamadanSettingsView()
        case .display: DisplayView()
        case .about: AboutView()
        case .support: SupportView()
        case .privacy: PrivacyView()
        case .credits: CreditsView()
        #if GLASSES
        case .glasses: GlassesSettingsView()
        #endif
        }
    }

    private func link(_ route: SettingsRoute, _ label: RowLabel) -> some View {
        NavigationLink(value: route) { label }
    }

    private var asrNote: String {
        switch model.settings.asr {
        case .automatic: String(localized: "Automatic: as my local mosque")
        case .standard: String(localized: "Standard (Shafi'i, Maliki, Hanbali) replaces your local mosque's Asr")
        case .hanafi: String(localized: "Hanafi replaces your local mosque's Asr")
        }
    }

    private var theme: String {
        switch model.settings.theme {
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    private var scheduledNote: String {
        if model.permission == .denied { return String(localized: "Notifications are off, so no alerts are scheduled.") }
        if model.permission == .notDetermined { return String(localized: "Notifications are not allowed yet.") }
        guard let through = model.schedule?.through else { return String(localized: "No alerts are scheduled.") }
        return String(localized: "Alerts are scheduled through \(model.clock.date(LocalDay(through, in: model.clock.timeZone))).")
    }
}
