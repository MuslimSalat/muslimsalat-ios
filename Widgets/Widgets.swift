import SwiftUI
import WidgetKit
import MuslimSalatKit
import MuslimSalatUI

@main
struct MuslimSalatWidgetBundle: WidgetBundle {
    var body: some Widget {
        PrayerTimesWidget()
        AstrolabeWidget()
        PrayerLiveActivity()
    }
}

/// Home Screen and Lock Screen widgets, drawn from the times and settings the app saved in the App Group.
/// They never use the network: the app refreshes the cache and then asks for a new timeline.
struct PrayerTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.muslimsalat.app.times", provider: PrayerProvider()) { entry in
            PrayerEntryView(entry: entry)
        }
        .configurationDisplayName("Prayer times")
        .description("The next prayer with a countdown, and today's times.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}

/// The astrolabe clock, a second widget to add beside the plain one.
struct AstrolabeWidget: Widget {
    var body: some WidgetConfiguration {
        // Each entry draws the whole instrument, so plan half a day at a time.
        StaticConfiguration(kind: "com.muslimsalat.app.astrolabe", provider: PrayerProvider(hours: 12)) { entry in
            AstrolabeEntryView(entry: entry)
        }
        .configurationDisplayName("Astrolabe")
        .description("The prayer astrolabe, with the next prayer and its countdown.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct AstrolabeEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    let entry: PrayerEntry

    var body: some View {
        Group {
            if case .times(let snapshot) = entry.content {
                if mode == .fullColor {
                    switch family {
                    case .systemMedium: MediumAstrolabeView(snapshot)
                    case .systemLarge: LargeAstrolabeView(snapshot)
                    default: SmallAstrolabeView(snapshot)
                    }
                } else {
                    // A tinted Home Screen would flatten the brass to one blob: show the plain layout.
                    Group {
                        switch family {
                        case .systemMedium: MediumPrayerView(snapshot)
                        case .systemLarge: LargePrayerView(snapshot)
                        default: SmallPrayerView(snapshot)
                        }
                    }
                    .padding(16)
                }
            } else {
                Text(entry.content.message ?? "")
                    .font(.system(size: 14))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.ink)
                    .padding(16)
            }
        }
        .environment(\.colorScheme, .dark)
        .containerBackground(for: .widget) { Theme.night }
    }
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let content: PrayerContent
    var theme: ThemeChoice = .system
}

struct PrayerProvider: TimelineProvider {
    var hours: Double = 36

    func placeholder(in context: Context) -> PrayerEntry { Sample.entry(at: .now) }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        let store = SharedStore.standard()
        let entry = PrayerEntry(date: .now, content: PrayerContent(cache: store.cache, settings: store.settings, at: .now),
                                theme: store.settings.theme)
        // The widget gallery before setup shows what the widget will look like.
        if context.isPreview, entry.content.message != nil { return completion(Sample.entry(at: .now)) }
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let store = SharedStore.standard()
        let settings = store.settings
        let now = Date()
        guard let cache = store.cache else {
            return completion(Timeline(entries: [PrayerEntry(date: now, content: .noPlace, theme: settings.theme)], policy: .after(now + 3600)))
        }
        let entries = Moments.upcoming(timetable: cache.timetable, settings: settings, from: now, hours: hours).map {
            PrayerEntry(date: $0, content: PrayerContent(cache: cache, settings: settings, at: $0), theme: settings.theme)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// London in winter, for the placeholder and the widget gallery.
enum Sample {
    static func entry(at now: Date) -> PrayerEntry {
        // A zone where it is 12:40 right now, so the sample's countdown runs at any hour instead of reading 0:00.
        let seconds = Int(now.timeIntervalSince1970) % 86_400
        var offset = (12 * 3600 + 40 * 60 - seconds) / 60 * 60
        if offset < -10 * 3600 { offset += 86_400 }
        if offset > 14 * 3600 { offset -= 86_400 }
        let zone = TimeZone(secondsFromGMT: offset)!
        let today = LocalDay(now, in: zone)
        let days = (-1...2).map { offset in
            let day = today.adding(days: offset)
            return RawDay(date_for: day.description, fajr: "6:05 am", shurooq: "7:47 am", dhuhr: "11:57 am", asr: "1:37 pm",
                          maghrib: "3:55 pm", isha: "5:33 pm", hijri_date: nil, imsak: nil, iftar: nil)
        }
        let info = PlaceInfo(city: "London", state: "", country: "UK", countryCode: "GB", timeZoneID: zone.identifier,
                             latitude: 51.5081, longitude: -0.128, qibla: 119, methodName: "")
        let table = Timetable(info: info, days: days)
        guard let model = DayModel(timetable: table, settings: AppSettings(), now: now) else {
            return PrayerEntry(date: now, content: .noPlace)
        }
        return PrayerEntry(date: now, content: .times(PrayerSnapshot(model: model, clock: Clock(timeZone: zone, use24Hour: nil), place: "London")))
    }
}

struct PrayerEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var system
    let entry: PrayerEntry

    /// Widgets wear the brand's night navy, unless Light is chosen in the app.
    private var scheme: ColorScheme { entry.theme == .light ? .light : .dark }

    private var isAccessory: Bool {
        family == .accessoryInline || family == .accessoryCircular || family == .accessoryRectangular
    }

    var body: some View {
        Group {
            if case .times(let snapshot) = entry.content {
                switch family {
                case .systemMedium: MediumPrayerView(snapshot)
                case .systemLarge: LargePrayerView(snapshot)
                case .accessoryInline: InlinePrayerView(snapshot)
                case .accessoryCircular: CircularPrayerView(snapshot)
                case .accessoryRectangular: RectangularPrayerView(snapshot)
                default: SmallPrayerView(snapshot)
                }
            } else {
                message
            }
        }
        .environment(\.colorScheme, isAccessory ? system : scheme)
        .containerBackground(for: .widget) {
            if isAccessory { Color.clear } else { Theme.background.environment(\.colorScheme, scheme) }
        }
    }

    @ViewBuilder private var message: some View {
        switch family {
        case .accessoryInline: Text("Open MuslimSalat")
        case .accessoryCircular: Image("tab-today").resizable().scaledToFit().padding(14)
        default:
            Text(entry.content.message ?? "")
                .font(.system(size: 14))
                .multilineTextAlignment(.center)
                .foregroundStyle(isAccessory ? .primary : Theme.ink)
        }
    }
}
