import SwiftUI
import ImageIO
import CoreText
import MuslimSalatKit

/// How much of the astrolabe is drawn: the full instrument for the large widget,
/// and a bold one that still reads in a small square.
public enum AstrolabeLevel: Sendable {
    case full, far

    var window: Double { self == .full ? 198 : 226 }
    var path: Double { self == .full ? 173 : 202 }
    var well: Double { self == .full ? 111 : 172 }
    var scale: Double { self == .full ? 1 : 1.45 }
    var thickness: Double { self == .full ? 7.5 : 13 }
    /// Countdown, name and time sizes in the 600-unit space.
    var sizes: (big: Double, name: Double, at: Double) { self == .full ? (54, 24, 22) : (86, 42, 36) }
    /// The drawing's own box: the full one has the crown above the ring.
    var box: CGRect { self == .full ? CGRect(x: 32, y: -22, width: 536, height: 592) : CGRect(x: 34, y: 34, width: 532, height: 536) }
    var body: String { self == .full ? "body_full" : "body_far" }
}

/// The prayer astrolabe of the Vision Pro app (night plate): a 24-hour brass dial, noon at the top.
/// The fixed brass is a picture; everything that moves is drawn here from `AstrolabeModel`.
public struct AstrolabeDial: View {
    let snapshot: PrayerSnapshot
    let level: AstrolabeLevel

    public init(_ snapshot: PrayerSnapshot, level: AstrolabeLevel) {
        self.snapshot = snapshot
        self.level = level
    }

    public var body: some View {
        let box = level.box
        GeometryReader { proxy in
            let k = proxy.size.width / box.width
            ZStack {
                if let model = AstrolabeModel(snapshot.model, in: snapshot.clock.timeZone) {
                    Canvas { context, _ in
                        context.scaleBy(x: k, y: k)
                        context.translateBy(x: -box.minX, y: -box.minY)
                        // Widgets have little memory: decode the brass no larger than it is shown.
                        Painter(model: model, level: level, pixels: min(1200, Int(600 * k * 3))).draw(&context)
                    }
                }
                centre(k: k)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(box.width / box.height, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(snapshot.name) \(snapshot.time)"))
    }

    private func centre(k: Double) -> some View {
        let s = level.sizes
        func at(_ y: Double) -> CGPoint { CGPoint(x: (300 - level.box.minX) * k, y: (y - level.box.minY) * k) }
        return ZStack {
            Text(snapshot.name).font(.serif(s.name * k, fixed: true)).foregroundStyle(Brass.sun)
                .lineLimit(1).minimumScaleFactor(0.6).frame(width: level.well * 1.5 * k)
                .position(at(300 - s.big * 0.8))
            snapshot.countdown.font(.serif(s.big * k, fixed: true)).foregroundStyle(Brass.cream)
                .multilineTextAlignment(.center)
                .lineLimit(1).minimumScaleFactor(0.5).frame(width: level.well * 1.7 * k)
                .position(at(303))
            Text(snapshot.time).font(.system(size: s.at * k, weight: .semibold)).foregroundStyle(Brass.pale)
                .lineLimit(1).minimumScaleFactor(0.6).frame(width: level.well * 1.5 * k)
                .position(at(300 + s.big * 0.84))
        }
    }
}

/// The colours of the instrument. It looks the same in light and dark.
enum Brass {
    static let ink = Color(hex: 0x3A2503)
    static let sun = Color(hex: 0xFFD064)
    static let cream = Color(hex: 0xFFF8E6)
    static let pale = Color(hex: 0xC9D0EA)
    static let line = Color(hex: 0xE8BE55)
}

/// Draws one frame of the astrolabe in the 600-unit space.
private struct Painter {
    let model: AstrolabeModel
    let level: AstrolabeLevel
    let pixels: Int
    let C = CGPoint(x: 300, y: 300)

    /// A brass layer picture (see apps/vision-pro/design/layers.py), no more than `size` pixels across.
    func layer(_ name: String, size: Int) -> Image? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: max(64, size)] as CFDictionary
        guard let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Layers"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        return Image(decorative: image, scale: 1)
    }

    func pt(_ r: Double, _ deg: Double) -> CGPoint {
        let t = deg * .pi / 180
        return CGPoint(x: 300 + r * sin(t), y: 300 - r * cos(t))
    }

    func circle(_ r: Double, at p: CGPoint? = nil) -> Path {
        let c = p ?? C
        return Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
    }

    func arc(_ r: Double, _ a0: Double, _ a1: Double) -> Path {
        var path = Path()
        let steps = max(2, Int(abs(a1 - a0) / 2))
        for i in 0...steps {
            let p = pt(r, a0 + (a1 - a0) * Double(i) / Double(steps))
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        return path
    }

    /// SVG-style radial gradient inside a circle's box: centre and radius as fractions of the box.
    func radial(_ stops: [(Double, UInt32)], in r: Double, cx: Double = 0.5, cy: Double = 0.5, rf: Double = 0.5, at centre: CGPoint? = nil) -> GraphicsContext.Shading {
        let c = centre ?? C
        let box = CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)
        return .radialGradient(Gradient(stops: stops.map { .init(color: Color(hex: $0.1), location: $0.0) }),
                               center: CGPoint(x: box.minX + cx * box.width, y: box.minY + cy * box.height),
                               startRadius: 0, endRadius: rf * box.width)
    }

    var brass: Gradient {
        Gradient(stops: [.init(color: Color(hex: 0xFFF3C2), location: 0), .init(color: Color(hex: 0xE8BE55), location: 0.5), .init(color: Color(hex: 0xA57318), location: 1)])
    }

    func glow(_ ctx: inout GraphicsContext, at p: CGPoint, radius: Double) {
        ctx.fill(circle(radius, at: p), with: .radialGradient(
            Gradient(stops: [.init(color: Color(hex: 0xFFE08A).opacity(0.95), location: 0.2), .init(color: Color(hex: 0xFFC84A).opacity(0), location: 1)]),
            center: p, startRadius: 0, endRadius: radius))
    }

    func draw(_ ctx: inout GraphicsContext) {
        let ink = Brass.ink
        // fixed brass
        if level == .full, let img = layer(model.ramadan ? "crown_ramadan" : "crown", size: pixels) {
            ctx.draw(ctx.resolve(img), in: CGRect(x: 0, y: -60, width: 600, height: 160))
        }
        if let img = layer(level.body, size: pixels) { ctx.draw(ctx.resolve(img), in: CGRect(x: 0, y: 0, width: 600, height: 600)) }

        // the window: night, with the day lit from sunrise to Maghrib
        let win = level.window
        ctx.fill(circle(win + 4), with: .linearGradient(brass, startPoint: CGPoint(x: 100, y: 100), endPoint: CGPoint(x: 500, y: 500)))
        ctx.stroke(circle(win + 4), with: .color(ink), lineWidth: 2)
        ctx.fill(circle(win - 1), with: radial([(0, 0x2B3C86), (0.6, 0x17225A), (1, 0x0A0F2E)], in: win - 1, cx: 0.4, cy: 0.3, rf: 0.8))
        ctx.stroke(circle(win - 1), with: .color(ink), lineWidth: 1.5)

        let day = model.daySector
        var sector = Path()
        sector.move(to: C)
        sector.addPath(arc(win - 2, day.lowerBound, day.upperBound))
        sector.addLine(to: C)
        ctx.fill(sector, with: .radialGradient(
            Gradient(stops: [.init(color: Color(hex: 0x6F93E0), location: 0), .init(color: Color(hex: 0x3D57AE), location: 0.55), .init(color: Color(hex: 0x25347A), location: 1)]),
            center: CGPoint(x: 300, y: 130), startRadius: 0, endRadius: 230))
        for angle in [day.lowerBound, day.upperBound] {
            var line = Path(); line.move(to: C); line.addLine(to: pt(win - 3, angle))
            ctx.stroke(line, with: .color(Brass.line.opacity(0.8)), lineWidth: 1.6)
        }
        // altitude circles and azimuth lines, as engraved on the plate
        ctx.drawLayer { plate in
            plate.clip(to: circle(win - 3))
            plate.opacity = level == .full ? 0.26 : 0.18
            for i in 1...7 { plate.stroke(circle(win + 14 - Double(i) * 24, at: CGPoint(x: 300, y: 300 - Double(i) * 13)), with: .color(Brass.line), lineWidth: 1.2) }
            for k in [-4, -3, -2, -1, 1, 2, 3, 4] {
                var p = Path(); p.move(to: CGPoint(x: 300, y: 195))
                p.addQuadCurve(to: CGPoint(x: 300 + Double(k) * 36, y: 505), control: CGPoint(x: 300 + Double(k) * 52, y: 290))
                plate.stroke(p, with: .color(Brass.line), lineWidth: 1)
            }
        }
        // the rete turns with the rule
        if level == .full, let img = layer("rete", size: pixels) {
            ctx.drawLayer { rete in
                rete.opacity = 0.85
                rete.translateBy(x: 300, y: 300)
                rete.rotate(by: .degrees(model.ruleAngle))
                rete.translateBy(x: -300, y: -300)
                rete.draw(rete.resolve(img), in: CGRect(x: 0, y: 0, width: 600, height: 600))
            }
        }

        // the sun's path, the elapsed and the remaining arcs
        let rp = level.path
        ctx.stroke(circle(rp), with: .color(Brass.line.opacity(0.85)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [2, 8]))
        if let e = model.elapsed {
            ctx.stroke(arc(rp, e.lowerBound, e.upperBound), with: .color(Color(hex: 0x7F92DE)), style: StrokeStyle(lineWidth: level.thickness, lineCap: .round))
        }
        if let r = model.remaining {
            ctx.stroke(arc(rp, r.lowerBound, r.upperBound), with: .color(Brass.sun), style: StrokeStyle(lineWidth: level.thickness + 2, lineCap: .round))
        }
        drawBeads(&ctx, radius: rp)
        drawRule(&ctx, radius: rp)

        // the centre
        let well = level.well
        ctx.drawLayer { shadowed in
            shadowed.addFilter(.shadow(color: .black.opacity(0.45), radius: 3, x: 2, y: 4))
            shadowed.fill(circle(well), with: .linearGradient(brass, startPoint: CGPoint(x: 100, y: 100), endPoint: CGPoint(x: 500, y: 500)))
        }
        ctx.stroke(circle(well), with: .color(ink), lineWidth: 2)
        ctx.fill(circle(well - 8), with: radial([(0, 0x1D2A63), (1, 0x0B1030)], in: well - 8, cx: 0.45, cy: 0.32, rf: 0.75))
        ctx.stroke(circle(well - 8), with: .color(ink), lineWidth: 1.5)
        ctx.stroke(circle(well - 13), with: .color(Brass.sun.opacity(0.55)), lineWidth: 1)
        let dots = level == .full ? 48 : 36
        for i in 0..<dots { ctx.fill(circle(level == .full ? 1.5 : 1.9, at: pt(well - 4, Double(i) * 360 / Double(dots))), with: .color(ink)) }
        if level == .full, let img = layer("dome_cream", size: pixels / 6) {
            let k = model.ramadan ? 0.34 : 0.42, cy = model.ramadan ? 442.0 : 449.0
            ctx.draw(ctx.resolve(img), in: CGRect(x: 300 - 100 * k, y: cy - 80 * k, width: 200 * k, height: 160 * k))
        }
    }

    func drawBeads(_ ctx: inout GraphicsContext, radius rp: Double) {
        let ink = Brass.ink
        let scale = level.scale
        for bead in model.beads {
            let p = pt(rp, bead.angle)
            if bead.isHollow {
                ctx.fill(circle(6.5 * scale, at: p), with: .color(Color(hex: 0x10172E)))
                ctx.stroke(circle(6.5 * scale, at: p), with: .color(Brass.cream), lineWidth: 2.6)
                continue
            }
            if bead.isNext {
                ctx.drawLayer { halo in
                    halo.opacity = 0.75
                    glow(&halo, at: p, radius: 34 * scale)
                }
                ctx.stroke(circle(20 * scale, at: p), with: .color(Brass.sun), lineWidth: 4 * scale)
                ctx.fill(circle(12.5 * scale, at: p), with: .color(Brass.sun))
                ctx.stroke(circle(12.5 * scale, at: p), with: .color(ink), lineWidth: 1.5)
            } else {
                if bead.isCurrent { ctx.stroke(circle(15.5 * scale, at: p), with: .color(Brass.sun), lineWidth: 2.5) }
                ctx.drawLayer { dot in
                    dot.opacity = bead.isPast && !bead.isCurrent ? 0.55 : 1
                    dot.fill(circle(10 * scale, at: p), with: .color(Brass.cream))
                    dot.stroke(circle(10 * scale, at: p), with: .color(ink), lineWidth: 1.5)
                }
            }
            if level == .full { drawLabel(&ctx, bead: bead, radius: rp) }
        }
    }

    /// The engraved Arabic names.
    func drawLabel(_ ctx: inout GraphicsContext, bead: AstrolabeModel.Bead, radius rp: Double) {
        let name: String = switch bead.prayer {
        case .fajr: "الفجر"
        case .sunrise: "الشروق"
        case .dhuhr: bead.isJumuah ? "الجمعة" : "الظهر"
        case .asr: "العصر"
        case .maghrib: model.ramadan ? "الإفطار" : "المغرب"
        case .isha: "العشاء"
        }
        let p = pt(rp - 38, bead.angle)
        let wrapped = (bead.angle + 180).truncatingRemainder(dividingBy: 360)
        let norm = wrapped < 0 ? wrapped + 360 : wrapped
        let rot = (-100...100).contains(norm - 180) ? bead.angle : bead.angle + 180
        let size = bead.isNext ? 26.0 : 22.0
        let colour = bead.isNext || bead.isCurrent ? Brass.sun : Brass.cream
        ctx.drawLayer { label in
            label.opacity = bead.isPast && !bead.isCurrent ? 0.62 : 1
            label.translateBy(x: p.x, y: p.y - 2)
            label.rotate(by: .degrees(rot))
            // Shapes, not text: iOS can fail to find a bundled font when it draws a saved widget.
            let letters = outline(name, size: size)
            for (dx, dy) in [(-1.6, 0.0), (1.6, 0.0), (0.0, -1.6), (0.0, 1.6), (-1.1, -1.1), (1.1, 1.1), (-1.1, 1.1), (1.1, -1.1)] {
                label.fill(letters.offsetBy(dx: dx, dy: dy), with: .color(Color(hex: 0x0B1030)))
            }
            label.fill(letters, with: .color(colour))
        }
    }

    /// An Arabic word in Amiri as a path, centred on zero.
    func outline(_ word: String, size: Double) -> Path {
        let font = CTFontCreateWithName("AmiriQuran-Regular" as CFString, size, nil)
        let key = NSAttributedString.Key(kCTFontAttributeName as String)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: word, attributes: [key: font]))
        var ascent: CGFloat = 0, descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        let word = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let used = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
            for i in 0..<CTRunGetGlyphCount(run) {
                var glyph = CGGlyph(), at = CGPoint.zero
                CTRunGetGlyphs(run, CFRange(location: i, length: 1), &glyph)
                CTRunGetPositions(run, CFRange(location: i, length: 1), &at)
                if let shape = CTFontCreatePathForGlyph(used, glyph, nil) {
                    word.addPath(shape, transform: CGAffineTransform(translationX: at.x, y: at.y))
                }
            }
        }
        // CoreText counts upwards from the baseline; the canvas counts downwards.
        return Path(word).applying(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: -width / 2, ty: (ascent - descent) / 2))
    }

    /// The brass rule points at now, with the sun by day and the crescent at night.
    func drawRule(_ ctx: inout GraphicsContext, radius rp: Double) {
        let ink = Brass.ink
        let inner = level.well + 3
        ctx.drawLayer { rule in
            rule.addFilter(.shadow(color: .black.opacity(0.45), radius: 3, x: 2, y: 4))
            rule.translateBy(x: 300, y: 300)
            rule.rotate(by: .degrees(model.ruleAngle))
            var blade = Path()
            blade.move(to: CGPoint(x: -5.5, y: -inner))
            blade.addLine(to: CGPoint(x: -2.6, y: -232))
            blade.addLine(to: CGPoint(x: 0, y: -247))
            blade.addLine(to: CGPoint(x: 2.6, y: -232))
            blade.addLine(to: CGPoint(x: 5.5, y: -inner))
            blade.closeSubpath()
            rule.fill(blade, with: .linearGradient(brass, startPoint: CGPoint(x: -6, y: -240), endPoint: CGPoint(x: 6, y: -inner)))
            rule.stroke(blade, with: .color(ink), lineWidth: 1.6)
        }
        let p = pt(rp, model.ruleAngle)
        let k = level == .full ? 1.0 : 1.4
        if model.isDay {
            glow(&ctx, at: p, radius: 30 * k)
            ctx.fill(circle(11.5 * k, at: p), with: .color(Color(hex: 0xFFE9A0)))
            ctx.stroke(circle(11.5 * k, at: p), with: .color(Color(hex: 0xA96A0B)), lineWidth: 2)
        } else {
            ctx.fill(circle(15 * k, at: p), with: .color(Color(hex: 0x10172E)))
            ctx.stroke(circle(15 * k, at: p), with: .color(ink), lineWidth: 1.5)
            // the crescent: a disc with a bite out of it
            let r = 10 * k
            let moon = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
            let bite = Path(ellipseIn: CGRect(x: p.x - r + r * 0.62, y: p.y - r - r * 0.18, width: 2 * r * 0.9, height: 2 * r * 0.9))
            ctx.fill(moon.subtracting(bite), with: .color(Color(hex: 0xFFF4D6)))
        }
    }
}

// MARK: The three sizes of the Astrolabe widget

/// Small: the dial fills the square.
public struct SmallAstrolabeView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        AstrolabeDial(snapshot, level: .far).padding(5)
    }
}

/// Medium: the dial on the left, the day's five times beside it.
public struct MediumAstrolabeView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        HStack(spacing: 10) {
            AstrolabeDial(snapshot, level: .far)
            VStack(spacing: 0) {
                Text(snapshot.ramadan ?? snapshot.place)
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Brass.pale)
                    .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 8)
                ForEach(snapshot.strip) { row in
                    HStack(spacing: 4) {
                        Text(Words.row(row))
                        Spacer(minLength: 4)
                        Text(snapshot.clock.time(row.time)).monospacedDigit()
                    }
                    .font(.system(size: 14, weight: row.state == .now || row.state == .next ? .bold : .medium))
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.horizontal, 8)
                    .frame(maxHeight: .infinity)
                    .foregroundStyle(row.state == .next || row.state == .now ? Brass.sun : row.state == .past ? Brass.pale.opacity(0.65) : Brass.cream)
                    .background(row.state == .now ? Brass.sun.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(8)
    }
}

/// Large: the whole instrument, with the place, date and neighbouring times in the corners the ring leaves.
public struct LargeAstrolabeView: View {
    let snapshot: PrayerSnapshot
    public init(_ snapshot: PrayerSnapshot) { self.snapshot = snapshot }

    public var body: some View {
        ZStack {
            AstrolabeDial(snapshot, level: .full).padding(.vertical, 6)
            VStack {
                HStack(alignment: .top) {
                    corner(snapshot.place, nil, .leading)
                    Spacer()
                    if let hijri = snapshot.model.hijri {
                        corner("\(hijri.day)", Words.hijriMonth(hijri.month), .trailing)
                    }
                }
                Spacer()
                HStack(alignment: .bottom) {
                    if let sunrise = snapshot.model.rows.first(where: { $0.kind == .prayer(.sunrise) }) {
                        corner(Words.row(sunrise), snapshot.clock.time(sunrise.time), .leading)
                    }
                    Spacer()
                    if let following = snapshot.model.following {
                        corner(Words.prayer(following.prayer, jumuah: following.isJumuah, iftar: following.isIftar),
                               snapshot.clock.time(following.time), .trailing)
                    }
                }
            }
        }
        .padding(12)
    }

    private func corner(_ top: String, _ bottom: String?, _ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(top).font(.system(size: 13, weight: .bold)).foregroundStyle(Brass.cream)
            if let bottom { Text(bottom).font(.system(size: 11, weight: .medium)).foregroundStyle(Brass.pale) }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}
