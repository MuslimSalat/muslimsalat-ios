import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

struct DisplayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section("Clock") {
                Picker("Clock", selection: Binding(get: { model.clock.use24Hour }, set: { value in model.change { $0.use24Hour = value } })) {
                    Text("12-hour").tag(false)
                    Text("24-hour").tag(true)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("hours")
            }
            .listRowBackground(Theme.card)
            Section("Theme") {
                Picker("Theme", selection: Binding(get: { model.settings.theme }, set: { value in model.change { $0.theme = value } })) {
                    Text("System").tag(ThemeChoice.system)
                    Text("Light").tag(ThemeChoice.light)
                    Text("Dark").tag(ThemeChoice.dark)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("theme")
            }
            .listRowBackground(Theme.card)
            Section {
                Button { openSystemSettings() } label: {
                    RowLabel(title: String(localized: "Language"), subtitle: String(localized: "Opens iOS Settings"), value: language)
                }
                Toggle(isOn: Binding(get: { model.settings.liveActivity }, set: { value in model.change { $0.liveActivity = value } })) {
                    RowLabel(title: String(localized: "Live Activity countdown"), subtitle: String(localized: "Starts when you open the app"))
                }
                .tint(Theme.gold)
            }
            .listRowBackground(Theme.card)
            Section {
                NavigationLink(value: SettingsRoute.about) { RowLabel(title: String(localized: "About MuslimSalat"), value: Config.version) }
                    .accessibilityIdentifier("about")
                Link(destination: Config.howWeCalculate) { RowLabel(title: String(localized: "How times are calculated"), value: "muslimsalat.com") }
                NavigationLink(value: SettingsRoute.privacy) { RowLabel(title: String(localized: "Privacy policy")) }
            } header: {
                Text("About")
            } footer: {
                Text("No account, no ads, no analytics. Your place is sent to muslimsalat.com only to fetch prayer times.")
            }
            .listRowBackground(Theme.card)
        }
        .themedList()
        .navigationTitle("Display and general")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale.current.localizedString(forIdentifier: code)?.localizedCapitalized ?? code
    }
}

struct AboutView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image("logo").resizable().scaledToFit().frame(width: 104, height: 104).accessibilityHidden(true)
                    Text("MuslimSalat").font(.serif(24, relativeTo: .title2))
                    Text("Version \(Config.version)").font(.footnote).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
            }
            .listRowBackground(Color.clear)
            if let version = model.updateState.newVersion {
                Section {
                    Button { model.openStore() } label: {
                        RowLabel(title: String(localized: "Update available"), subtitle: String(localized: "Opens the App Store"), value: version, icon: "arrow.down.circle")
                    }
                }
                .listRowBackground(Theme.card)
            }
            if model.tips.isAvailable {
                Section {
                    NavigationLink(value: SettingsRoute.support) {
                        RowLabel(title: String(localized: "Support MuslimSalat"), subtitle: String(localized: "Optional. Every feature is free."), icon: "heart")
                    }
                    .accessibilityIdentifier("support")
                }
                .listRowBackground(Theme.card)
            }
            Section {
                RowLabel(title: String(localized: "Times and methods"), subtitle: String(localized: "Refreshed by themselves when they change on the server"), value: checked)
                Link(destination: Config.howWeCalculate) { RowLabel(title: String(localized: "How times are calculated"), value: "muslimsalat.com") }
                NavigationLink(value: SettingsRoute.credits) { RowLabel(title: String(localized: "Credits")) }
                NavigationLink(value: SettingsRoute.privacy) { RowLabel(title: String(localized: "Privacy policy")) }
            }
            .listRowBackground(Theme.card)
        }
        .themedList()
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .task { if !model.tips.loaded || model.tips.products.isEmpty { await model.tips.load() } }
    }

    private var checked: String {
        guard let date = model.memory.checkedAt ?? model.cache?.fetchedAt else { return String(localized: "Not yet") }
        if Calendar.current.isDate(date, inSameDayAs: model.now()) { return String(localized: "Checked today") }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(PrivacyText.sections, id: \.title) { section in
                    Text(section.title).font(.serif(20, relativeTo: .headline)).accessibilityAddTraits(.isHeader)
                    Text(section.body).font(.callout)
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Privacy policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The same words as `store/privacy-policy.md`.
enum PrivacyText {
    struct Section { var title: String; var body: String }
    static let sections: [Section] = [
        .init(title: "In short", body: "MuslimSalat has no accounts, no ads, no analytics and no tracking. It sends only what is needed to work out your prayer times."),
        .init(title: "Your place", body: "To fetch prayer times, the app sends muslimsalat.com either your device's position (rounded to four decimal places, about 11 metres) or the city you searched for, with the calculation method and Asr if you chose them, and a key that identifies the app, the same on every device. Like any web server, muslimsalat.com also receives your IP address and may keep it in its logs. If you use automatic location, Apple's location service is asked for the name of your town. Location is optional: you can search for a city instead."),
        .init(title: "What stays on your device", body: "Your settings, saved places and downloaded times are kept on your device. Alerts are scheduled on the device itself. Compass and motion readings are used only to draw the Qibla and are never sent anywhere."),
        .init(title: "In-app purchases", body: "You may support the app with an optional tip. Apple handles the payment; we never see your card or Apple Account details. We receive Apple's sales reports, which tell us which tips were bought but not who you are."),
        .init(title: "Updates", body: "The app asks muslimsalat.com whether times, methods or the app itself have changed. That request carries no information about you beyond what any web request carries."),
        .init(title: "Children and changes", body: "We do not knowingly collect personal information from anyone. If this policy changes, the new text will appear here and on muslimsalat.com."),
        .init(title: "Contact", body: "Questions: through muslimsalat.com."),
    ]
}

struct CreditsView: View {
    var body: some View {
        List {
            Section {
                RowLabel(title: String(localized: "Prayer times and methods"), subtitle: "muslimsalat.com")
                RowLabel(title: String(localized: "Adhan recording and compass art"), subtitle: "MuslimSalat.com")
                RowLabel(title: "Fraunces", subtitle: "The Fraunces Project Authors · SIL Open Font License 1.1")
                RowLabel(title: "Amiri Quran", subtitle: "The Amiri Project Authors · SIL Open Font License 1.1")
            }
            .listRowBackground(Theme.card)
        }
        .themedList()
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}
