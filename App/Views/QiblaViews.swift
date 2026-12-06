import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

/// The website's astrolabe: a layered dial that turns with the device, a needle and the Kaaba on the bearing.
struct QiblaDial: View {
    var size: CGFloat
    /// nil: no compass, north is up.
    var heading: Double?
    var qibla: Double
    var facing: Bool

    var body: some View {
        let heading = heading ?? 0
        VStack(spacing: 4) {
            if self.heading != nil {
                Triangle().fill(Theme.gold).frame(width: 22, height: 16)
            }
            ZStack {
                Circle()
                    .fill(facing ? Color(hex: 0xFFD064).opacity(0.55) : Color(hex: 0x7896FF).opacity(0.2))
                    .padding(size * 0.09)
                    .blur(radius: facing ? 32 : 24)
                    .scaleEffect(facing ? 1.18 : 1.05)
                Group {
                    layer("qibla-throne", -heading)
                    layer("qibla-body", -heading)
                    layer("qibla-rete", -heading + 24)
                    layer("qibla-kaaba", qibla - heading)
                    layer("qibla-needle", qibla - heading)
                    layer("qibla-hub", 0)
                }
            }
            .frame(width: size, height: size)
            .animation(.easeOut(duration: 0.2), value: heading)
            .animation(.easeInOut(duration: 0.3), value: facing)
        }
        .accessibilityElement()
        .accessibilityLabel("Qibla compass, Qibla \(Int(qibla.rounded())) degrees from north")
    }

    private func layer(_ name: String, _ degrees: Double) -> some View {
        Image(name).resizable().scaledToFit().rotationEffect(.degrees(degrees))
    }

    private struct Triangle: Shape {
        func path(in rect: CGRect) -> Path {
            Path { p in
                p.move(to: CGPoint(x: rect.minX, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
                p.closeSubpath()
            }
        }
    }
}

/// What the compass and the saved place say together.
@MainActor
struct QiblaReading {
    var qibla: Double
    var kilometres: Double
    var heading: Double?
    var fromDevice: Bool

    init?(model: AppModel) {
        if let here = model.compass.here {
            qibla = Qibla.bearing(from: here)
            kilometres = Qibla.distanceKilometres(from: here)
            fromDevice = true
        } else if let info = model.timetable?.info {
            qibla = info.qibla
            kilometres = Qibla.distanceKilometres(from: info.coordinate)
            fromDevice = false
        } else {
            return nil
        }
        heading = model.compass.heading
    }

    var turn: Double? { heading.map { Qibla.turn(heading: Qibla.normalised($0), qibla: qibla) } }
    var facing: Bool { turn.map { abs($0) <= Qibla.tolerance } ?? false }
    var degrees: Int { Int(qibla.rounded()) }
    var distance: String { Int(kilometres.rounded()).formatted() }

    var status: String {
        guard let turn else { return String(localized: "\(degrees)° from north") }
        if facing { return String(localized: "You are facing the Qibla") }
        let amount = Int(abs(turn).rounded())
        return turn > 0 ? String(localized: "Turn right \(amount)°") : String(localized: "Turn left \(amount)°")
    }

    var detail: String {
        heading == nil ? String(localized: "\(distance) km to Makkah") : String(localized: "\(degrees)° from north · \(distance) km to Makkah")
    }
}

struct QiblaScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        GeometryReader { space in
            VStack(spacing: 8) {
                if let reading = QiblaReading(model: model) {
                    let needsHelp = reading.heading != nil && (model.compass.unsure || !model.compass.flat)
                    VStack(spacing: 2) {
                        Text("Qibla").font(.serif(30, relativeTo: .title)).accessibilityAddTraits(.isHeader)
                        Text(reading.fromDevice ? String(localized: "Qibla from your location") : String(localized: "Qibla from \(model.placeName)"))
                            .font(.footnote).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                    QiblaDial(size: max(180, min(space.size.width - 56, space.size.height - (needsHelp || reading.heading == nil ? 360 : 240), 460)),
                              heading: reading.heading, qibla: reading.qibla, facing: reading.facing)
                    Spacer(minLength: 0)
                    Text(reading.status)
                        .font(.serif(28, relativeTo: .title2))
                        .foregroundStyle(reading.facing ? Theme.goldText : Theme.ink)
                        .multilineTextAlignment(.center)
                        .monospacedDigit()
                        .accessibilityIdentifier("qibla-status")
                    Text(reading.detail).font(.subheadline).foregroundStyle(Theme.muted)
                    if needsHelp { calibration }
                    if reading.heading == nil {
                        NoteBox(icon: "info.circle", text: String(localized: "No true-north compass here (location off, or no sensor). The dial is north up: line its top with north, then follow the needle."))
                    }
                } else {
                    Spacer()
                    Text("Choose a place first: the Qibla is worked out from it.").foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    Spacer()
                }
            }
            .padding(16)
            .readableWidth(560)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.night.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .toolbarColorScheme(.dark, for: .tabBar)
        .sensoryFeedback(.success, trigger: QiblaReading(model: model)?.facing ?? false) { was, now in !was && now }
        .onAppear { model.compass.start() }
        .onDisappear { model.compass.stop() }
    }

    private var calibration: some View {
        VStack(spacing: 6) {
            FigureOfEight().stroke(Theme.warn, lineWidth: 2.5).frame(width: 96, height: 44).accessibilityHidden(true)
            Text(model.compass.unsure ? "The compass is not sure yet. Move your device in a figure of eight, away from metal and magnetic cases. Hold it flat." : "Hold your device flat.")
                .font(.footnote)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(Theme.warn)
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Theme.warnBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private struct FigureOfEight: Shape {
        func path(in rect: CGRect) -> Path {
            Path { p in
                let steps = 100
                for i in 0...steps {
                    let t = Double(i) / Double(steps) * 2 * .pi
                    let point = CGPoint(x: rect.midX + rect.width / 2 * sin(t), y: rect.midY + rect.height / 2 * sin(2 * t))
                    if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
                }
            }
        }
    }
}

/// iPad: the compass beside, or under, today's times.
struct QiblaCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let reading = QiblaReading(model: model) {
            HStack(spacing: 22) {
                QiblaDial(size: 200, heading: reading.heading, qibla: reading.qibla, facing: reading.facing)
                VStack(alignment: .leading, spacing: 6) {
                    Text(reading.status).font(.serif(26, relativeTo: .title2))
                    Text(reading.detail).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .foregroundStyle(Theme.ink)
            .background(Theme.night, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .environment(\.colorScheme, .dark)
            .onAppear { model.compass.start() }
            .onDisappear { model.compass.stop() }
        }
    }
}
