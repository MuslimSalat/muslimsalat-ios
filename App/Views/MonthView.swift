import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

extension AppModel {
    /// The place the person chose, as the website's links name it.
    var shareRequest: TimesRequest? { settings.request ?? cache?.request }
}

/// Shares a link to the website for this place: the system share sheet, with one line of text and the link, so
/// WhatsApp and others build a preview from the page's own picture.
struct ShareButton: View {
    @Environment(AppModel.self) private var model
    var kind: ShareLinks.Kind
    var day: LocalDay

    var body: some View {
        if let request = model.shareRequest {
            let url = ShareLinks.url(kind, request: request, day: day).absoluteString
            let line = line
            ShareLink(item: "\(line)\n\(url)", subject: Text(line)) {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel("Share")
            .accessibilityIdentifier("share")
        }
    }

    private var line: String {
        let place = model.placeName
        switch kind {
        case .today: return String(localized: "Prayer times for \(place), \(model.clock.shortDate(day))")
        case .month: return String(localized: "Prayer times for \(place), \(model.clock.monthYear(day))")
        case .ramadan: return String(localized: "Ramadan prayer times for \(place)")
        }
    }
}

/// The saved days of a month as a table, so the days ahead can be looked up. Only days the app has saved are shown.
struct MonthView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var width
    @State private var chosen: LocalDay?

    private var today: LocalDay { LocalDay(model.now(), in: model.clock.timeZone) }
    private var first: LocalDay { chosen ?? today.firstOfMonth }

    private func days(in first: LocalDay) -> [PrayerDay] {
        (0...first.daysLeftInMonth).compactMap { model.timetable?[first.adding(days: $0)] }
    }

    var body: some View {
        let first = first
        let shown = days(in: first)
        let previous = first.adding(days: -1).firstOfMonth
        let next = first.firstOfNextMonth
        let adjustment = model.settings.hijriAdjustment
        let ramadan = shown.contains { model.timetable?.isRamadan($0.day, adjustment: adjustment) == true }
        let linkDay = first == today.firstOfMonth ? today : first
        let ramadanLink = model.timetable?.isRamadan(linkDay, adjustment: adjustment) == true
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    header(first: first, previous: previous, next: next)
                    if shown.isEmpty {
                        Text("No saved times for this month. Connect to the internet to get them.")
                            .foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                            .padding(24)
                    } else {
                        table(shown, ramadan: ramadan)
                        if !model.methodName.isEmpty {
                            Text("Times: \(model.methodName)").font(.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                        }
                    }
                }
                .padding(16)
                .readableWidth(width == .regular ? 700 : 640)
            }
            .onAppear { proxy.scrollTo(today, anchor: .center) }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Month")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { ShareButton(kind: ramadanLink ? .ramadan : .month, day: linkDay) }
        }
    }

    private func header(first: LocalDay, previous: LocalDay, next: LocalDay) -> some View {
        HStack {
            step("chevron.left", "Previous month", "month-prev", enabled: !days(in: previous).isEmpty) { chosen = previous }
            Spacer()
            VStack(spacing: 2) {
                Text(model.clock.monthYear(first)).font(.serif(24, relativeTo: .title2))
                Text(model.placeName).font(.footnote).foregroundStyle(Theme.muted)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            step("chevron.right", "Next month", "month-next", enabled: !days(in: next).isEmpty) { chosen = next }
        }
    }

    private func step(_ symbol: String, _ label: LocalizedStringKey, _ id: String, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(enabled ? Theme.goldText : Theme.dim)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    /// Fajr to Isha. In Ramadan, Imsak comes first and Maghrib is called Iftar.
    private func columns(ramadan: Bool) -> [(title: String, time: (PrayerDay) -> Date)] {
        var list: [(String, (PrayerDay) -> Date)] = []
        if ramadan { list.append((String(localized: "Imsak"), { $0.imsak ?? $0.fajr })) }
        for prayer in Prayer.allCases {
            list.append((Words.prayer(prayer, iftar: ramadan && prayer == .maghrib), { $0[prayer] }))
        }
        return list
    }

    private func table(_ days: [PrayerDay], ramadan: Bool) -> some View {
        let columns = columns(ramadan: ramadan)
        let large = width == .regular
        let dayWidth: CGFloat = large ? 64 : 46
        return VStack(spacing: 0) {
            HStack(spacing: 2) {
                Color.clear.frame(width: dayWidth, height: 1)
                ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                    Text(column.title).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
                }
            }
            .font(.system(size: large ? 13 : 11, weight: .semibold))
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            ForEach(days, id: \.day) { item in
                let isToday = item.day == today
                let past = item.day < today
                Divider().overlay(Theme.line)
                HStack(spacing: 2) {
                    Text(model.clock.shortDay(item.day))
                        .font(.system(size: large ? 14 : 12, weight: isToday || item.day.isFriday ? .bold : .medium))
                        .foregroundStyle(isToday || item.day.isFriday ? Theme.goldText : past ? Theme.dim : Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: dayWidth, alignment: .leading)
                    ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                        Text(model.clock.time(column.time(item), suffix: false))
                            .font(.system(size: large ? 15 : 12, weight: isToday ? .bold : .regular))
                            .monospacedDigit()
                            .foregroundStyle(isToday ? Theme.goldText : past ? Theme.dim : Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 6)
                .frame(minHeight: large ? 40 : 34)
                .background(isToday ? Theme.goldSoft : .clear, in: RoundedRectangle(cornerRadius: 8))
                .id(item.day)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(rowLabel(item, columns))
                .accessibilityIdentifier("month-\(item.day.description)")
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .card()
    }

    private func rowLabel(_ item: PrayerDay, _ columns: [(title: String, time: (PrayerDay) -> Date)]) -> String {
        ([model.clock.date(item.day)] + columns.map { "\($0.title) \(model.clock.time($0.time(item)))" }).joined(separator: ", ")
    }
}
