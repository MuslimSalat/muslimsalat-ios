#if DEBUG
import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

/// MS_GALLERY=1: the widget views at their real sizes, for looking at and for screenshots.
struct WidgetGallery: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let content = PrayerContent(cache: model.cache, settings: model.settings, at: model.now())
        ScrollView {
            if case .times(let s) = content {
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        tile(SmallPrayerView(s), 170, 170)
                        astrolabe(SmallAstrolabeView(s), 170, 170)
                    }
                    astrolabe(MediumAstrolabeView(s), 364, 170)
                    astrolabe(LargeAstrolabeView(s), 364, 382)
                    tile(MediumPrayerView(s), 364, 170)
                    tile(LargePrayerView(s), 364, 382)
                    VStack(spacing: 12) {
                        InlinePrayerView(s)
                        HStack(spacing: 14) {
                            CircularPrayerView(s).frame(width: 76, height: 76).background(.white.opacity(0.14), in: Circle())
                            RectangularPrayerView(s).padding(8).frame(width: 172, height: 76).background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(20).foregroundStyle(.white).background(Color(hex: 0x25306A), in: RoundedRectangle(cornerRadius: 24))
                }
                .padding()
            } else {
                Text(content.message ?? "")
            }
        }
        .background(Color(hex: 0x3A4470))
    }

    private func tile<V: View>(_ view: V, _ w: CGFloat, _ h: CGFloat) -> some View {
        view.padding(16).frame(width: w, height: h)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 24))
            .environment(\.colorScheme, .dark)
    }

    private func astrolabe<V: View>(_ view: V, _ w: CGFloat, _ h: CGFloat) -> some View {
        view.frame(width: w, height: h)
            .background(Theme.night, in: RoundedRectangle(cornerRadius: 24))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .environment(\.colorScheme, .dark)
    }
}
#endif
