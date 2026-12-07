import SwiftUI
import MuslimSalatKit

/// One instant of the saved times, as a widget draws it.
public struct PrayerSnapshot: Sendable {
    public var model: DayModel
    public var clock: Clock
    public var place: String

    public init(model: DayModel, clock: Clock, place: String) {
        self.model = model
        self.clock = clock
        self.place = place
    }

    public var next: DayModel.Upcoming? { model.next }
    public var name: String { next.map { Words.prayer($0.prayer, jumuah: $0.isJumuah, iftar: $0.isIftar) } ?? "" }
    public var time: String { next.map { clock.time($0.time) } ?? "" }
    /// "Ramadan 3", only in Ramadan.
    public var ramadan: String? { model.ramadanDay.map { String(localized: "Ramadan \($0)") } }

    /// Ticks by itself, with no network and no new timeline entry.
    public var countdown: Text {
        guard let next else { return Text(verbatim: "") }
        return Text(timerInterval: model.now...max(model.now, next.time), countsDown: true)
    }

    public var then: String? {
        model.following.map {
            String(localized: "then \(Words.prayer($0.prayer, jumuah: $0.isJumuah, iftar: $0.isIftar)) \(clock.time($0.time))")
        }
    }

    /// The five times of the medium widget; in Ramadan, Imsak and Iftar take their places.
    var strip: [DayModel.Row] {
        let showImsak = model.rows.contains { $0.kind == .imsak }
        return model.rows.filter { row in
            switch row.kind {
            case .suhoor: false
            case .imsak: true
            case .prayer(let p): p != .sunrise && !(showImsak && p == .asr)
            }
        }
    }
}

/// What there is to draw.
public enum PrayerContent: Sendable {
    case times(PrayerSnapshot)
    case noPlace
    case ranOut

    public init(cache: TimesCache?, settings: AppSettings, at date: Date) {
        guard let cache else { self = .noPlace; return }
        let table = cache.timetable
        guard let model = DayModel(timetable: table, settings: settings, now: date) else { self = .ranOut; return }
        self = .times(PrayerSnapshot(model: model, clock: Clock(timeZone: table.timeZone, use24Hour: settings.use24Hour), place: cache.info.city))
    }

    public var message: String? {
        switch self {
        case .times: nil
        case .noPlace: String(localized: "Open MuslimSalat to choose a place.")
        case .ranOut: String(localized: "Saved times have run out. Open MuslimSalat.")
        }
    }
}

public struct SmallPrayerView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(snapshot.ramadan ?? snapshot.place).lineLimit(1)
                Spacer(minLength: 0)
                Text(snapshot.time).lineLimit(1).layoutPriority(1)
            }
            .font(.system(size: 12))
            .foregroundStyle(Theme.muted)
            DayArch(progress: snapshot.model.progress, dots: snapshot.model.dots, lineWidth: 4, halo: Theme.background)
                .frame(minHeight: 30, maxHeight: .infinity)
            VStack(alignment: .leading, spacing: 0) {
                Text(snapshot.name).font(.serif(21, fixed: true)).foregroundStyle(Theme.goldText)
                snapshot.countdown.font(.serif(30, fixed: true))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .foregroundStyle(Theme.ink)
        .accessibilityElement(children: .combine)
    }
}

public struct MediumPrayerView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    private var heading: String {
        let date = snapshot.ramadan ?? snapshot.model.hijri.map { "\($0.day) \(Words.hijriMonth($0.month))" }
        return [snapshot.place, date].compactMap { $0 }.joined(separator: " · ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(heading).font(.system(size: 12)).foregroundStyle(Theme.muted).lineLimit(1)
            Spacer(minLength: 2)
            HStack(alignment: .firstTextBaseline) {
                Text(snapshot.name).font(.serif(24, fixed: true)).foregroundStyle(Theme.goldText)
                Spacer(minLength: 8)
                snapshot.countdown.font(.serif(34, fixed: true)).multilineTextAlignment(.trailing)
            }
            .lineLimit(1)
            Spacer(minLength: 2)
            HStack(spacing: 2) {
                ForEach(snapshot.strip) { row in
                    VStack(spacing: 2) {
                        Text(Words.row(row)).font(.system(size: 11))
                        Text(snapshot.clock.time(row.time, suffix: false)).font(.system(size: 13, weight: .bold)).monospacedDigit()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(row.state == .now ? Theme.goldText : Theme.ink)
                    .background(row.state == .now ? Theme.goldSoft : .clear, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .foregroundStyle(Theme.ink)
    }
}

public struct LargePrayerView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(snapshot.place)
                Spacer(minLength: 8)
                Text(snapshot.model.hijri.map(Words.hijri) ?? "")
            }
            .font(.system(size: 12))
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            HStack(alignment: .firstTextBaseline) {
                Text("\(snapshot.name) in").font(.serif(22, fixed: true)).foregroundStyle(Theme.goldText)
                Spacer(minLength: 8)
                snapshot.countdown.font(.serif(38, fixed: true)).multilineTextAlignment(.trailing)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            VStack(spacing: 0) {
                ForEach(snapshot.model.rows.filter { $0.kind != .suhoor }) { row in
                    let strong = row.state == .now || row.state == .next
                    HStack {
                        Text(Words.row(row))
                        Spacer()
                        Text(snapshot.clock.time(row.time)).monospacedDigit()
                    }
                    .font(.system(size: 15, weight: strong ? .bold : .medium))
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .frame(maxHeight: .infinity)
                    .foregroundStyle(row.state == .now ? Theme.goldText : row.state == .past ? Theme.dim : Theme.ink)
                    .background(row.state == .now ? Theme.goldSoft : .clear, in: RoundedRectangle(cornerRadius: 9))
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .foregroundStyle(Theme.ink)
    }
}

/// Lock Screen, one line above the clock: "Asr in 57:12".
public struct InlinePrayerView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        Text("\(snapshot.name) in \(snapshot.countdown)")
    }
}

/// Lock Screen ring from the last prayer to the next.
public struct CircularPrayerView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        if let next = snapshot.next {
            ProgressView(timerInterval: snapshot.model.intervalStart...max(snapshot.model.intervalStart, next.time), countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                VStack(spacing: 0) {
                    Text(snapshot.name).font(.system(size: 11))
                    Text(snapshot.clock.time(next.time, suffix: false)).font(.system(size: 15, weight: .bold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .progressViewStyle(.circular)
            .accessibilityLabel(Text(verbatim: "\(snapshot.name) \(snapshot.clock.time(next.time))"))
        }
    }
}

public struct RectangularPrayerView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "\(snapshot.name) · \(snapshot.time)").font(.system(size: 14, weight: .bold))
            snapshot.countdown.font(.system(size: 22, weight: .semibold)).monospacedDigit()
            if let then = snapshot.then { Text(then).font(.system(size: 12)) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
