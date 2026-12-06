import ActivityKit
import SwiftUI
import WidgetKit
import MuslimSalatUI

/// The countdown to the next prayer on the Lock Screen and in the Dynamic Island.
/// Once the prayer has come and the app has not run since, it says so instead of counting.
struct PrayerLiveActivity: Widget {
    private static let navy = Color(hex: 0x10172E)
    private static let quiet = Color(hex: 0xC3CBE4)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            LockScreen(context: context)
                .environment(\.colorScheme, .dark)
                .activityBackgroundTint(Self.navy)
                .activitySystemActionForegroundColor(Theme.gold)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(state.name).font(.serif(24, fixed: true)).foregroundStyle(Color(hex: 0xE8B83A))
                        Text(verbatim: "\(state.time) · \(context.attributes.place)").font(.system(size: 13)).foregroundStyle(Self.quiet)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(context: context)
                        .font(.serif(40, fixed: true))
                        .multilineTextAlignment(.trailing)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        Bar(context: context)
                        HStack {
                            Text(state.then)
                            Spacer()
                            Text("Qibla \(context.attributes.qibla)°")
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(Self.quiet)
                        .lineLimit(1)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                HStack(spacing: 5) {
                    Image("tab-today").renderingMode(.template).resizable().scaledToFit().frame(width: 18, height: 18)
                    Text(state.name).font(.system(size: 14, weight: .bold)).lineLimit(1)
                }
                .foregroundStyle(Color(hex: 0xE8B83A))
            } compactTrailing: {
                Countdown(context: context)
                    .font(.system(size: 14, weight: .semibold))
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 58)
                    .minimumScaleFactor(0.7)
            } minimal: {
                Countdown(context: context)
                    .font(.system(size: 11, weight: .bold))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(Color(hex: 0xE8B83A))
            }
            .keylineTint(Color(hex: 0xE8B83A))
        }
    }

    private struct LockScreen: View {
        let context: ActivityViewContext<PrayerActivityAttributes>

        var body: some View {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image("logo").resizable().scaledToFit().frame(width: 34, height: 34).clipShape(RoundedRectangle(cornerRadius: 8))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(context.state.name).font(.serif(20, fixed: true)).foregroundStyle(Color(hex: 0xE8B83A))
                        Text(verbatim: "\(context.state.time) · \(context.attributes.place)").font(.system(size: 12)).foregroundStyle(Color(hex: 0xAEB6C8))
                    }
                    .lineLimit(1)
                    Spacer(minLength: 8)
                    Countdown(context: context)
                        .font(.serif(36, fixed: true))
                        .multilineTextAlignment(.trailing)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: 160, alignment: .trailing)
                }
                Bar(context: context)
                HStack {
                    Text(context.state.startLabel)
                    Spacer()
                    Text(context.isStale ? String(localized: "Open MuslimSalat") : context.state.endLabel)
                }
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: 0xAEB6C8))
            }
            .foregroundStyle(Color(hex: 0xF3F1EA))
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
        }
    }

    private struct Countdown: View {
        let context: ActivityViewContext<PrayerActivityAttributes>

        var body: some View {
            if context.isStale {
                Text(verbatim: "0:00")
            } else {
                Text(timerInterval: context.state.start...max(context.state.start, context.state.end), countsDown: true)
            }
        }
    }

    private struct Bar: View {
        let context: ActivityViewContext<PrayerActivityAttributes>

        var body: some View {
            ProgressView(timerInterval: context.state.start...max(context.state.start, context.state.end), countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.linear)
            .tint(Color(hex: 0xE8B83A))
            .accessibilityHidden(true)
        }
    }
}
