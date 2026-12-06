import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

/// An iPad has no vibration motor.
@MainActor var offeredModes: [AlertMode] {
    UIDevice.current.userInterfaceIdiom == .pad ? AlertMode.allCases.filter { $0 != .vibrate } : AlertMode.allCases
}

private func shortMode(_ mode: AlertMode) -> String {
    switch mode {
    case .vibrate: String(localized: "Vibrate")
    case .silent: String(localized: "Silent")
    default: Words.mode(mode)
    }
}

private func preReminderName(_ minutes: Int) -> String {
    minutes == 0 ? String(localized: "Off") : String(localized: "\(minutes) min")
}

struct AlertsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section("Set all five prayers") {
                Picker("Set all five prayers", selection: Binding<AlertMode?>(get: { model.settings.commonMode }, set: { value in
                    if let value { model.change { $0.setAll(value) } }
                })) {
                    ForEach(offeredModes) { Text(shortMode($0)).tag(AlertMode?.some($0)) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("set-all")
            }
            .listRowBackground(Theme.card)
            Section {
                ForEach(Prayer.allCases) { prayer in
                    NavigationLink(value: SettingsRoute.prayer(prayer)) {
                        RowLabel(title: Words.prayer(prayer), value: shortMode(model.settings.mode(prayer)), icon: Words.symbol(model.settings.mode(prayer)))
                    }
                    .accessibilityIdentifier("prayer-\(prayer.rawValue)")
                }
            }
            .listRowBackground(Theme.card)
            Section {
                Picker("Remind me before", selection: Binding(get: { model.settings.commonPreReminder ?? -1 }, set: { value in
                    guard value >= 0 else { return }
                    model.change { s in Prayer.five.forEach { s.setPreReminder(value, for: $0) } }
                })) {
                    if model.settings.commonPreReminder == nil { Text("Mixed").tag(-1) }
                    ForEach(AppSettings.preReminderChoices, id: \.self) { Text(preReminderName($0)).tag($0) }
                }
                VStack(alignment: .leading) {
                    HStack {
                        Text("Adhan volume in the app")
                        Spacer()
                        Text(model.settings.adhanVolume.formatted(.percent.precision(.fractionLength(0)))).foregroundStyle(Theme.muted)
                    }
                    Slider(value: Binding(get: { model.settings.adhanVolume }, set: { value in model.change { $0.adhanVolume = value } }), in: 0.1...1)
                        .tint(Theme.gold)
                        .accessibilityLabel("Adhan volume in the app")
                }
                Toggle("Play in app on silent", isOn: Binding(get: { model.settings.playOnSilent }, set: { value in model.change { $0.playOnSilent = value } }))
                    .tint(Theme.gold)
            } footer: {
                Text("A notification can play 30 seconds at most, so it gives the first 18 seconds of the adhan at your ringer volume. The full adhan plays when you tap it, or by itself while the app is open. To hear it during a Focus, allow Time Sensitive notifications for MuslimSalat.")
            }
            .listRowBackground(Theme.card)
        }
        .themedList()
        .navigationTitle("Alerts")
    }
}

struct PrayerAlertView: View {
    @Environment(AppModel.self) private var model
    var prayer: Prayer

    var body: some View {
        List {
            Section {
                ForEach(offeredModes.filter { AlertMode.allowed(for: prayer).contains($0) }) { mode in
                    ChoiceRow(title: Words.mode(mode), subtitle: explain(mode), icon: Words.symbol(mode), selected: model.settings.mode(prayer) == mode) {
                        model.change { $0.setMode(mode, for: prayer) }
                    }
                    .accessibilityIdentifier("mode-\(mode.rawValue)")
                }
            } footer: {
                if prayer == .sunrise { Text("Sunrise marks the end of Fajr. It never has an adhan.") }
            }
            .listRowBackground(Theme.card)
            if prayer != .sunrise {
                Section {
                    if prayer == .fajr {
                        RowLabel(title: String(localized: "Fajr recording"),
                                 subtitle: AdhanPlayer.hasFajrRecording ? nil : String(localized: "A recording with the extra Fajr line will appear here"),
                                 value: AdhanPlayer.hasFajrRecording ? String(localized: "Fajr") : String(localized: "Standard"))
                    }
                    Picker("Remind me before", selection: Binding(get: { model.settings.preReminder(prayer) }, set: { value in
                        model.change { $0.setPreReminder(value, for: prayer) }
                    })) {
                        ForEach(AppSettings.preReminderChoices, id: \.self) { Text(preReminderName($0)).tag($0) }
                    }
                }
                .listRowBackground(Theme.card)
            }
            Section {
                if prayer != .sunrise {
                    Button(model.player.isPlaying ? "Stop" : "Play adhan", systemImage: model.player.isPlaying ? "stop.fill" : "play.fill") {
                        if model.player.isPlaying { model.player.stop() } else { model.play(prayer) }
                    }
                    .buttonStyle(PlainCapsuleButton())
                }
                Button("Send a test notification") { Task { await model.sendTest(prayer) } }
                    .buttonStyle(TextButton())
                    .disabled(model.permission == .denied)
            } footer: {
                Text(model.permission == .denied ? "Notifications are off in iOS Settings." : "The test arrives in five seconds. Lock the screen to hear it as it will sound.")
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets())
        }
        .themedList()
        .navigationTitle(Words.prayer(prayer))
        .onDisappear { if model.adhan == nil { model.player.stop() } }
    }

    private func explain(_ mode: AlertMode) -> String {
        switch mode {
        case .adhan: String(localized: "The call to prayer")
        case .chime: String(localized: "A short ring")
        case .vibrate: String(localized: "Follows your iPhone's haptics setting")
        case .silent: String(localized: "Shows on screen, no sound")
        case .off: String(localized: "Nothing")
        }
    }
}

struct RamadanSettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section("Suhoor reminder, before Imsak") {
                Picker("Suhoor reminder, before Imsak", selection: Binding(get: { model.settings.suhoorMinutes }, set: { value in model.change { $0.suhoorMinutes = value } })) {
                    ForEach(AppSettings.suhoorChoices, id: \.self) { value in
                        Text(value == 0 ? String(localized: "Off") : "\(value)").tag(value)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("suhoor")
            }
            .listRowBackground(Theme.card)
            Section {
                Toggle(isOn: Binding(get: { model.settings.imsakAlert }, set: { value in model.change { $0.imsakAlert = value } })) {
                    RowLabel(title: String(localized: "Imsak alert"), subtitle: String(localized: "Chime. Stop eating soon; Fajr ends suhoor."))
                }
                .tint(Theme.gold)
            } footer: {
                Text("Suhoor and Imsak never play the adhan. Iftar is the Maghrib adhan.")
            }
            .listRowBackground(Theme.card)
            Section {
                Picker("Hijri date adjustment", selection: Binding(get: { model.settings.hijriAdjustment }, set: { value in model.change { $0.hijriAdjustment = value } })) {
                    ForEach(-2...2, id: \.self) { Text($0 > 0 ? "+\($0)" : "\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("hijri-adjustment")
            } header: {
                Text("Hijri date adjustment")
            } footer: {
                Text(hijriNote).accessibilityIdentifier("hijri-note")
            }
            .listRowBackground(Theme.card)
            Section {
                RowLabel(title: String(localized: "Ramadan mode"), subtitle: String(localized: "On during the ninth month"), value: String(localized: "Automatic"))
            }
            .listRowBackground(Theme.card)
        }
        .themedList()
        .navigationTitle("Ramadan")
    }

    private var hijriNote: String {
        let advice = String(localized: "Ramadan starts by your local moon sighting: adjust here if it differs from the calculated date.")
        guard let table = model.timetable else { return advice }
        let today = LocalDay(model.now(), in: table.timeZone)
        let adjustment = model.settings.hijriAdjustment
        guard let hijri = table.hijri(for: today, adjustment: adjustment) else { return advice }
        var note = String(localized: "Today reads \(Words.hijri(hijri)).") + " "
        if !hijri.isRamadan, let start = table.nextRamadanStart(after: today, adjustment: adjustment) {
            note += String(localized: "Ramadan is expected to begin about \(model.clock.dayMonth(start)).") + " "
        }
        return note + advice
    }
}
