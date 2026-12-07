import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var width

    var body: some View {
        NavigationStack { content }
    }

    private var content: some View {
        GeometryReader { space in
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let now = model.now(context.date)
                if let day = model.dayModel(at: now) {
                    if width == .regular && space.size.width > 900 && space.size.width > space.size.height {
                        wide(day, now: now)
                    } else {
                        ScrollView {
                            VStack(spacing: 10) {
                                column(day, now: now, large: width == .regular)
                                if width == .regular { QiblaCard() }
                            }
                            .padding(16)
                            .readableWidth(width == .regular ? 700 : 640)
                        }
                        .refreshable { await model.retry() }
                    }
                } else {
                    EmptyToday()
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                NavigationLink { MonthView() } label: { Image(systemName: "calendar") }
                    .accessibilityLabel("Month")
                    .accessibilityIdentifier("month")
                TodayShare()
            }
        }
    }

    private func wide(_ day: DayModel, now: Date) -> some View {
        ScrollView {
            HStack(alignment: .top, spacing: 20) {
                VStack(spacing: 12) { column(day, now: now, large: true) }.frame(maxWidth: .infinity)
                VStack(spacing: 14) {
                    QiblaCard()
                    ComingDays(day: day)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(24)
            .readableWidth(1200)
        }
    }

    @ViewBuilder
    private func column(_ day: DayModel, now: Date, large: Bool) -> some View {
        PlaceBar(day: day)
        TodayBanner(day: day)
        HeroCard(day: day, large: large)
        PrayerRows(day: day, large: large)
        TimesLine(day: day)
    }
}

/// Shares the day on show: after Isha that is tomorrow, the same as the screen.
private struct TodayShare: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            if let day = model.dayModel(at: model.now(context.date)) {
                ShareButton(kind: .today, day: day.shown.day)
            }
        }
    }
}

private struct PlaceBar: View {
    @Environment(AppModel.self) private var model
    var day: DayModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Button {
                    model.settingsPath = [.location]
                    model.tab = .settings
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "mappin.and.ellipse").foregroundStyle(Theme.goldText)
                        Text(model.placeName).font(.headline).lineLimit(1)
                        Image(systemName: "chevron.down").font(.caption.bold()).foregroundStyle(Theme.muted)
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.line))
                }
                .accessibilityLabel("Place: \(model.placeName)")
                .accessibilityHint("Changes the place")
                .accessibilityIdentifier("place")
                Spacer()
                if let number = day.ramadanDay {
                    Label("Ramadan \(number)", systemImage: "moon")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.goldText)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .background(Theme.goldSoft, in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.goldLine))
                        .accessibilityIdentifier("ramadan-chip")
                }
            }
            Text(dateLine)
                .font(.footnote)
                .foregroundStyle(Theme.muted)
                .padding(.leading, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var dateLine: String {
        var line = model.clock.date(day.today)
        if let hijri = model.timetable?.hijri(for: day.today, adjustment: model.settings.hijriAdjustment) {
            line += " · " + Words.hijri(hijri)
        }
        return line
    }
}

/// One banner at a time, the most pressing first. None of them blocks anything.
private struct TodayBanner: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    var day: DayModel

    var body: some View {
        let update = model.updateState.banner
        if case .required(_, let message) = update {
            NoteBox(icon: "exclamationmark.triangle", kind: .warn, title: String(localized: "Please update"),
                    text: message.isEmpty ? String(localized: "This version has a fault that matters. Your times and alerts keep working.") : message) {
                Button("Open App Store") { model.openStore() }.buttonStyle(NoteButton(filled: true))
            }
        } else if model.permission == .denied {
            NoteBox(icon: "bell.slash", kind: .warn, text: String(localized: "Notifications are off, so there will be no adhan.")) {
                Button("Open iOS Settings") { openSystemSettings() }.buttonStyle(NoteButton())
            }
        } else if model.permission == .notDetermined {
            NoteBox(icon: "bell", text: String(localized: "Allow notifications to hear the adhan when the app is closed.")) {
                Button("Allow notifications") { Task { await model.askForNotifications() } }.buttonStyle(NoteButton(filled: true))
            }
        } else if let until = runningOut {
            NoteBox(icon: "exclamationmark.triangle", kind: .warn,
                    text: String(localized: "Alerts are saved only until \(model.clock.weekday(LocalDay(until, in: model.clock.timeZone))). Connect to the internet to get next month.")) {
                Button("Update now") { Task { await model.retry() } }.buttonStyle(NoteButton())
            }
        } else if model.fetchFailed, let cache = model.cache {
            NoteBox(icon: "wifi.slash", text: String(localized: "Offline. Showing times saved on \(model.clock.dayMonth(LocalDay(cache.fetchedAt, in: model.clock.timeZone))). Your alerts still work."))
        } else if !model.settings.automaticLocation, let offset = model.clock.offset(from: .current, at: day.now) {
            let hours = offset.hours.formatted(.number.precision(.fractionLength(0...2)))
            NoteBox(icon: "clock", text: offset.ahead
                    ? String(localized: "\(model.placeName) time (\(hours) hours ahead of this device). Alerts arrive at the \(model.placeName) prayer times.")
                    : String(localized: "\(model.placeName) time (\(hours) hours behind this device). Alerts arrive at the \(model.placeName) prayer times.")) {
                Button("Use my location") { Task { _ = await model.useAutomaticLocation() } }.buttonStyle(NoteButton())
            }
        } else if case .available(let version, let message) = update {
            NoteBox(icon: "arrow.down.circle", title: String(localized: "Update available"),
                    text: message.isEmpty ? String(localized: "Version \(version).") : message) {
                HStack {
                    Button("Open App Store") { model.openStore() }.buttonStyle(NoteButton(filled: true))
                    Button("Not now") { model.dismissBanner() }.buttonStyle(NoteButton())
                }
            }
        } else if case .notice(_, let text, let url) = update {
            NoteBox(icon: "info.circle", title: String(localized: "Notice"), text: text) {
                HStack {
                    if let url { Button("Read more") { openURL(url) }.buttonStyle(NoteButton(filled: true)) }
                    Button("Dismiss") { model.dismissBanner() }.buttonStyle(NoteButton())
                }
            }
        }
    }

    private var runningOut: Date? {
        guard let schedule = model.schedule, schedule.dataRanOut, let through = schedule.through,
              through.timeIntervalSince(day.now) < 3 * 86400 else { return nil }
        return through
    }
}

@MainActor func openSystemSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
}

struct HeroCard: View {
    @Environment(AppModel.self) private var model
    var day: DayModel
    var large = false

    var body: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .bottom) {
                DayArch(progress: day.progress, dots: day.dots)
                if let next = day.next {
                    VStack(spacing: 0) {
                        Text(day.showsTomorrow ? "Next, tomorrow" : "Next prayer")
                            .font(.caption.weight(.semibold))
                            .textCase(.uppercase)
                            .kerning(0.8)
                            .foregroundStyle(Theme.goldText)
                        Text(Words.prayer(next.prayer, jumuah: next.isJumuah, iftar: next.isIftar))
                            .font(.serif(28, relativeTo: .title))
                            .accessibilityIdentifier("next-name")
                        Text(subtitle(next)).font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                }
            }
            .frame(maxWidth: large ? 500 : 330)
            .frame(height: large ? 180 : 145)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            if let next = day.next {
                Text(Clock.countdown(from: day.now, to: next.time))
                    .font(.serif(large ? 64 : 54, relativeTo: .largeTitle))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityIdentifier("countdown")
                    .accessibilityLabel("Time remaining \(Clock.countdown(from: day.now, to: next.time))")
            }
            if let strip = day.strip { RamadanStrip(strip: strip) }
        }
        .padding(.horizontal, 12)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .card()
    }

    private func subtitle(_ next: DayModel.Upcoming) -> String {
        let time = model.clock.time(next.time)
        if next.isIftar { return "\(Words.prayer(.maghrib)) · \(time)" }
        if next.day > day.today { return String(localized: "Tomorrow \(time)") }
        if !model.settings.automaticLocation && model.clock.offset(from: .current, at: day.now) != nil {
            return String(localized: "\(time) in \(model.placeName)")
        }
        return time
    }
}

private struct RamadanStrip: View {
    @Environment(AppModel.self) private var model
    var strip: DayModel.Strip

    var body: some View {
        let warn: Bool = if case .stopEating = strip { true } else { false }
        Group {
            switch strip {
            case .beforeImsak(let imsak):
                Text("**Imsak \(model.clock.time(imsak))** · eat and drink until Fajr")
            case .stopEating(let fajr):
                Text("**Imsak: stop eating soon**\nFajr ends suhoor at \(model.clock.time(fajr))")
            case .iftar:
                Text("One adhan at Maghrib: that is the time to break the fast")
            }
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
        .foregroundStyle(warn ? Theme.warn : Theme.goldText)
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(warn ? Theme.warnBackground : Theme.goldSoft, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityIdentifier("ramadan-strip")
    }
}

struct PrayerRows: View {
    @Environment(AppModel.self) private var model
    var day: DayModel
    var large = false

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(day.rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Theme.line) }
                line(row)
            }
        }
        .card()
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    private func line(_ row: DayModel.Row) -> some View {
        let name = Words.row(row)
        let note = Words.rowNote(row, ramadan: day.isRamadan)
        let time = model.clock.time(row.time)
        let colour: Color = switch row.state {
        case .past: Theme.dim
        case .now: Theme.goldText
        default: Theme.ink
        }
        let mode = alertMode(row)
        let height: CGFloat = large ? 50 : (day.isRamadan ? 40 : 45)
        return HStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(name).lineLimit(1)
                    if let note { Text(note).font(.caption.weight(.medium)).foregroundStyle(row.state == .past ? Theme.dim : Theme.muted).lineLimit(1) }
                }
                Spacer(minLength: 4)
                if row.state == .now { tag("Now", Theme.goldText) }
                if row.state == .next { tag("Next", Theme.muted) }
                Text(time).monospacedDigit().lineLimit(1)
            }
            .fontWeight(row.state == .now || row.state == .next ? .bold : .medium)
            .minimumScaleFactor(0.7)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([name, note, time, row.state == .now ? String(localized: "Now") : row.state == .next ? String(localized: "Next") : nil].compactMap { $0 }.joined(separator: ", "))
            .accessibilityIdentifier("row-\(identifier(row))")
            Button {
                switch row.kind {
                case .prayer(let p): model.settingsPath = [.alerts, .prayer(p)]
                default: model.settingsPath = [.ramadan]
                }
                model.tab = .settings
            } label: {
                Image(systemName: Words.symbol(mode))
                    .font(.footnote)
                    .foregroundStyle(row.state == .past ? Theme.dim : row.state == .now ? Theme.goldText : Theme.muted)
                    .frame(width: 44, height: min(height, 44))
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("\(name) alert: \(Words.mode(mode))")
            .accessibilityIdentifier("alert-\(identifier(row))")
        }
        .font(large ? .body : .callout)
        .foregroundStyle(colour)
        .padding(.leading, 14)
        .padding(.trailing, 4)
        .frame(minHeight: height)
        .background { Rectangle().fill(row.state == .now ? Theme.goldSoft : .clear) }
    }

    private func tag(_ text: LocalizedStringKey, _ colour: Color) -> some View {
        Text(text).font(.caption2.weight(.semibold)).textCase(.uppercase).kerning(0.6).foregroundStyle(colour)
    }

    private func identifier(_ row: DayModel.Row) -> String {
        switch row.kind {
        case .suhoor: "suhoor"
        case .imsak: "imsak"
        case .prayer(let p): p.rawValue
        }
    }

    private func alertMode(_ row: DayModel.Row) -> AlertMode {
        switch row.kind {
        case .suhoor: .chime
        case .imsak: model.settings.imsakAlert ? .chime : .off
        case .prayer(let p): model.settings.mode(p)
        }
    }
}

private struct TimesLine: View {
    @Environment(AppModel.self) private var model
    var day: DayModel

    var body: some View {
        VStack(spacing: 2) {
            if day.showsTomorrow, let isha = day.passedIsha {
                Text("Showing \(model.clock.weekday(day.shown.day)) · Isha today was \(model.clock.time(isha))")
            } else if day.imsakEqualsFajr {
                Text("Imsak is the same as Fajr for this method")
            }
            if !model.methodName.isEmpty {
                Button {
                    model.settingsPath = [.method]
                    model.tab = .settings
                } label: {
                    Text("Times: \(model.methodName)").frame(minHeight: 28)
                }
                .accessibilityIdentifier("times-line")
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.muted)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

/// Nothing to show yet: loading, no place, or never connected.
private struct EmptyToday: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 14) {
            if model.settings.request == nil {
                message("mappin.and.ellipse", "Where do you pray?", "Use your location or search for a city.")
                Button("Choose a place") {
                    model.settingsPath = [.location]
                    model.tab = .settings
                }
                .buttonStyle(GoldButton())
            } else if model.isLoading || (model.timetable == nil && !model.fetchFailed) {
                skeleton
            } else {
                message("wifi.slash", "Connect once to get started", "MuslimSalat needs the internet to save this month's times. After that it works offline.")
                Button("Try again") { Task { await model.retry() } }.buttonStyle(GoldButton())
            }
        }
        .padding(24)
        .readableWidth(500)
        .frame(maxHeight: .infinity)
    }

    private func message(_ icon: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        VStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 48, weight: .light)).foregroundStyle(Theme.goldText).accessibilityHidden(true)
            Text(title).font(.serif(28, relativeTo: .title))
            Text(text).foregroundStyle(Theme.muted)
        }
        .multilineTextAlignment(.center)
        .frame(maxHeight: .infinity)
    }

    private var skeleton: some View {
        VStack(spacing: 10) {
            RoundedRectangle(cornerRadius: Theme.cornerRadius).fill(Theme.card2).frame(height: 230)
            ForEach(0..<6, id: \.self) { _ in RoundedRectangle(cornerRadius: 12).fill(Theme.card2).frame(height: 44) }
            Spacer()
        }
        .accessibilityElement()
        .accessibilityLabel("Loading times")
    }
}

/// iPad: the next five days beside today.
struct ComingDays: View {
    @Environment(AppModel.self) private var model
    var day: DayModel

    var body: some View {
        let days = (1...5).compactMap { model.timetable?[day.shown.day.adding(days: $0)] }
        if !days.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("Coming days").font(.serif(18, relativeTo: .headline)).padding(.horizontal, 16).padding(.bottom, 6)
                Grid(horizontalSpacing: 4, verticalSpacing: 0) {
                    GridRow {
                        Text(verbatim: "")
                        ForEach(Prayer.allCases) { Text(Words.prayer($0)) }
                    }
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                    .padding(.vertical, 6)
                    ForEach(days, id: \.day) { item in
                        Divider().overlay(Theme.line)
                        GridRow {
                            Text(model.clock.shortDay(item.day))
                            ForEach(Prayer.allCases) { Text(model.clock.time(item[$0], suffix: false)).monospacedDigit() }
                        }
                        .font(.footnote)
                        .padding(.vertical, 8)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 8)
            }
            .padding(.vertical, 12)
            .card()
        }
    }
}
