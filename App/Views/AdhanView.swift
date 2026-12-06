import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

/// The full adhan on screen. Any tap stops it.
struct AdhanView: View {
    @Environment(AppModel.self) private var model
    var session: AdhanSession

    var body: some View {
        let player = model.player
        VStack(spacing: 14) {
            Text("Adhan").font(.footnote.weight(.semibold)).textCase(.uppercase).kerning(1.4).foregroundStyle(Theme.goldText)
            UnevenRoundedRectangle(topLeadingRadius: 118, bottomLeadingRadius: 16, bottomTrailingRadius: 16, topTrailingRadius: 118)
                .strokeBorder(Theme.goldLine, lineWidth: 2)
                .frame(maxWidth: 236, minHeight: 150, maxHeight: 290)
                .overlay {
                    Text(verbatim: "الله أكبر")
                        .font(.arabic(40))
                        .foregroundStyle(Theme.goldText)
                        .environment(\.layoutDirection, .rightToLeft)
                }
            Text(name).font(.serif(46, relativeTo: .largeTitle)).padding(.top, 8).accessibilityIdentifier("adhan-name")
            Text("\(model.clock.time(session.time)) · \(model.placeName)").foregroundStyle(Theme.muted)
            VStack(spacing: 6) {
                ProgressView(value: min(player.position, player.duration), total: max(player.duration, 1)).tint(Theme.gold)
                HStack {
                    Text(clock(player.position))
                    Spacer()
                    Text(clock(player.duration))
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
            }
            .padding(.top, 8)
            .accessibilityHidden(true)
            Spacer(minLength: 12)
            Button("Stop", systemImage: "stop.fill") { model.stopAdhan() }
                .buttonStyle(GoldButton(height: 64))
                .accessibilityIdentifier("stop-adhan")
            Text("Tap anywhere to stop").font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 28)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Theme.ink)
        .background(RadialGradient(colors: [Color(hex: 0x2A3570), Color(hex: 0x10172E)], center: .init(x: 0.5, y: 0.34), startRadius: 0, endRadius: 520).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .contentShape(Rectangle())
        .onTapGesture { model.stopAdhan() }
        .accessibilityAction(.escape) { model.stopAdhan() }
    }

    private var name: String {
        Words.prayer(session.prayer, jumuah: session.isJumuah, iftar: session.isIftar)
    }

    private func clock(_ seconds: TimeInterval) -> String {
        String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
    }
}
