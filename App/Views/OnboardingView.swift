import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

/// Welcome, Location, Alerts, then a summary. Location permission is never required.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model

    private enum Step { case welcome, location, alerts, done }
    @State private var step: Step = .welcome
    @State private var searching = false
    @State private var refused = false
    @State private var locating = false
    @State private var mode: AlertMode = .adhan

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: 14) {
                    switch step {
                    case .welcome: welcome
                    case .location: location
                    case .alerts: alerts
                    case .done: done
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(minHeight: space.size.height)
                .readableWidth(520)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
    }

    private func dots(_ current: Int) -> some View {
        HStack(spacing: 6) {
            ForEach(1...3, id: \.self) { i in
                Capsule().fill(i == current ? Theme.gold : Theme.line).frame(width: i == current ? 26 : 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Step \(current) of 3")
    }

    private func heading(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.serif(30, relativeTo: .title)).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var welcome: some View {
        dots(1)
        Spacer(minLength: 0)
        Image("logo").resizable().scaledToFit().frame(width: 190, height: 190).accessibilityHidden(true)
        Text(verbatim: "السلام عليكم").font(.arabic(30)).foregroundStyle(Theme.goldText).environment(\.layoutDirection, .rightToLeft)
        Text("Prayer on time, wherever you are").font(.serif(34, relativeTo: .largeTitle)).multilineTextAlignment(.center)
        Text("The adhan, today's times, the Qibla, and Ramadan when it comes. No account, no ads.")
            .foregroundStyle(Theme.muted).multilineTextAlignment(.center)
        Spacer(minLength: 0)
        Button("Get started") { step = .location }.buttonStyle(GoldButton()).accessibilityIdentifier("get-started")
    }

    @ViewBuilder
    private var location: some View {
        dots(2)
        heading("Where do you pray?")
        if searching {
            if refused {
                Text("Location is off for MuslimSalat. That is fine: search for your city instead.").foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            PlaceSearch { step = .alerts }
            if !model.settings.recentPlaces.isEmpty {
                VStack(spacing: 0) {
                    ForEach(model.settings.recentPlaces) { place in
                        Button {
                            model.change { $0.choose(place) }
                            step = .alerts
                        } label: {
                            RowLabel(title: place.name, value: place.region).padding(14)
                        }
                    }
                }
                .card()
            }
            Spacer(minLength: 0)
            if refused {
                Button("Turn on location in iOS Settings") { openSystemSettings() }.buttonStyle(TextButton())
            }
            Button("Use my location", systemImage: "mappin.and.ellipse") { useLocation() }.buttonStyle(TextButton())
        } else {
            Text("Your location gives the most exact times and a Qibla that turns with you. It is sent to muslimsalat.com only to work out your times.")
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            UnevenRoundedRectangle(topLeadingRadius: 95, bottomLeadingRadius: 16, bottomTrailingRadius: 16, topTrailingRadius: 95)
                .fill(Theme.card)
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 95, bottomLeadingRadius: 16, bottomTrailingRadius: 16, topTrailingRadius: 95).strokeBorder(Theme.goldLine, lineWidth: 2))
                .overlay {
                    if locating { ProgressView().controlSize(.large) }
                    else { Image(systemName: "mappin.and.ellipse").font(.system(size: 62, weight: .light)).foregroundStyle(Theme.gold) }
                }
                .frame(width: 190, height: 230)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            Button("Use my location", systemImage: "mappin.and.ellipse") { useLocation() }
                .buttonStyle(GoldButton())
                .disabled(locating)
                .accessibilityIdentifier("use-location")
            Button("Search for a city", systemImage: "magnifyingglass") { searching = true }
                .buttonStyle(PlainCapsuleButton())
                .accessibilityIdentifier("search-city")
        }
    }

    private func useLocation() {
        locating = true
        Task {
            if await model.useAutomaticLocation() {
                step = .alerts
            } else {
                refused = true
                searching = true
            }
            locating = false
        }
    }

    @ViewBuilder
    private var alerts: some View {
        dots(3)
        heading("How should we call you?")
        Text("For all five prayers. You can change each one later.").foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
        choice(.adhan, "Adhan", "The call to prayer")
        choice(.chime, "Chime", "A short ring")
        if offeredModes.contains(.vibrate) { choice(.vibrate, "Vibrate", "No sound") }
        NoteBox(icon: "info.circle", text: String(localized: "A notification can play 30 seconds at most. You hear the opening of the adhan; tap the notification for the whole adhan."))
        Spacer(minLength: 0)
        Text("iOS will ask to allow notifications.").font(.footnote).foregroundStyle(Theme.muted)
        Button("Allow notifications") {
            model.change { $0.setAll(mode) }
            Task {
                await model.askForNotifications()
                step = .done
            }
        }
        .buttonStyle(GoldButton())
        .accessibilityIdentifier("allow-notifications")
        Button("Not now") {
            model.change { $0.setAll(mode) }
            step = .done
        }
        .buttonStyle(TextButton())
        .accessibilityIdentifier("not-now")
    }

    private func choice(_ value: AlertMode, _ title: LocalizedStringKey, _ subtitle: LocalizedStringKey) -> some View {
        let on = mode == value
        return Button { mode = value } label: {
            HStack(spacing: 14) {
                Image(systemName: Words.symbol(value)).font(.title3).foregroundStyle(Theme.goldText).frame(width: 30)
                VStack(alignment: .leading) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.footnote).foregroundStyle(Theme.muted)
                }
                Spacer()
                if on { Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(Theme.goldText) }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(on ? Theme.goldSoft : Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).strokeBorder(on ? Theme.gold : Theme.line, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("choose-\(value.rawValue)")
    }

    @ViewBuilder
    private var done: some View {
        heading("You are all set")
        if let day = model.dayModel(at: model.now()), let next = day.next {
            Text("Next: \(Words.prayer(next.prayer, jumuah: next.isJumuah, iftar: next.isIftar)) at \(model.clock.time(next.time)) in \(model.placeName).")
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        VStack(spacing: 0) {
            summary(.location, "Location", model.settings.automaticLocation ? String(localized: "Automatic") : model.placeName, nil)
            Divider()
            summary(.method, "Method", String(localized: "Automatic"), model.methodName.isEmpty ? nil : String(localized: "Times: \(model.methodName)"))
            Divider()
            summary(.display, "Asr", String(localized: "Automatic"), String(localized: "As my local mosque"))
            Divider()
            summary(.alerts, "Alerts", Words.mode(mode), nil)
        }
        .card()
        Text("Tap a line to change it").font(.caption).foregroundStyle(Theme.muted)
        if model.timetable == nil {
            if model.isLoading {
                ProgressView("Fetching times…")
            } else {
                NoteBox(icon: "wifi.slash", kind: .warn, text: String(localized: "Could not fetch the times yet. Connect to the internet and try again.")) {
                    Button("Try again") { Task { await model.retry() } }.buttonStyle(NoteButton())
                }
            }
        } else if !model.notificationsAllowed {
            NoteBox(icon: "bell.slash", kind: .warn, text: String(localized: "Notifications are not on, so there will be no adhan while the app is closed."))
        } else if let days = model.schedule?.days, days > 0 {
            NoteBox(icon: "checkmark", kind: .ok, text: String(localized: "\(days) days of alerts are scheduled on this device. They work without internet."))
        }
        Spacer(minLength: 0)
        Button("Open today's times") { finish(nil) }.buttonStyle(GoldButton()).accessibilityIdentifier("open-today")
    }

    private func summary(_ route: SettingsRoute, _ title: LocalizedStringResource, _ value: String, _ subtitle: String?) -> some View {
        Button {
            // The Asr choice sits on the Settings screen itself.
            finish(route == .display ? .root : .route(route))
        } label: {
            HStack {
                RowLabel(title: String(localized: title), subtitle: subtitle, value: value)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.dim)
            }
            .padding(14)
        }
    }

    private enum Destination { case root, route(SettingsRoute) }

    private func finish(_ destination: Destination?) {
        if let destination {
            model.tab = .settings
            if case .route(let route) = destination { model.settingsPath = [route] } else { model.settingsPath = [] }
        } else {
            model.tab = .today
        }
        model.change { $0.onboarded = true }
    }
}
