import SwiftUI

/// The day drawn as an arch, as on the website: dots are the moments, the ring is now.
public struct DayArch: View {
    let progress: Double
    let dots: [Double]
    let lineWidth: CGFloat
    let track: Color
    let fill: Color
    /// The colour behind, drawn round the ring that marks now.
    let halo: Color

    public init(progress: Double, dots: [Double], lineWidth: CGFloat = 6, track: Color = Theme.line, fill: Color = Theme.gold, halo: Color = Theme.card) {
        self.progress = progress
        self.dots = dots
        self.lineWidth = lineWidth
        self.track = track
        self.fill = fill
        self.halo = halo
    }

    public var body: some View {
        Canvas { context, size in
            let inset = lineWidth * 2.2
            let centre = CGPoint(x: size.width / 2, y: size.height - inset * 0.75)
            let rx = size.width / 2 - inset, ry = size.height - inset * 1.7
            func point(_ f: Double) -> CGPoint {
                let a = Double.pi * (1 - f)
                return CGPoint(x: centre.x + rx * cos(a), y: centre.y - ry * sin(a))
            }
            func arc(to end: Double) -> Path {
                var path = Path()
                path.move(to: point(0))
                let steps = max(2, Int(end * 90))
                for i in 1...steps { path.addLine(to: point(end * Double(i) / Double(steps))) }
                return path
            }
            let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            context.stroke(arc(to: 1), with: .color(track), style: style)
            if progress > 0.001 { context.stroke(arc(to: progress), with: .color(fill), style: style) }
            func circle(_ p: CGPoint, _ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)) }
            for dot in dots {
                context.fill(circle(point(dot), lineWidth * 0.75), with: .color(dot <= progress ? fill : Theme.dim))
            }
            let now = point(progress)
            context.fill(circle(now, lineWidth * 1.9), with: .color(halo))
            context.fill(circle(now, lineWidth * 1.45), with: .color(fill))
        }
        .accessibilityHidden(true)
    }
}
