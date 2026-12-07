import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public extension Font {
    /// Fraunces for headings and the countdown, with figures that do not jitter. Follows Dynamic Type.
    static func serif(_ size: CGFloat, relativeTo style: Font.TextStyle = .body, weight: CGFloat = 600, fixed: Bool = false) -> Font {
        #if canImport(UIKit)
        // Fixed sizes are the widgets and the Live Activity. iOS draws those in another process, which
        // can lose track of a font file bundled with the app (after an update the file has moved), and
        // then shows the whole widget black. So they use the system serif.
        if fixed { return .system(size: size, weight: .semibold, design: .serif).monospacedDigit() }
        let scaled = UIFontMetrics(forTextStyle: style.uiStyle).scaledValue(for: size)
        func tag(_ s: String) -> Int { s.unicodeScalars.reduce(0) { $0 << 8 | Int($1.value) } }
        let variation: [Int: CGFloat] = [tag("wght"): weight, tag("opsz"): min(144, max(9, scaled))]
        let variationKey = UIFontDescriptor.AttributeName(rawValue: "NSCTFontVariationAttribute")
        // Letters the first file lacks come from the extended Latin one.
        let extended = UIFontDescriptor(fontAttributes: [.name: "FrauncEx-Regular", variationKey: variation])
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: "Fraunces-Regular",
            variationKey: variation,
            .cascadeList: [extended],
            .featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberSpacingType, UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector]],
        ])
        let font = UIFont(descriptor: descriptor, size: scaled)
        if font.familyName.hasPrefix("Fraunc") { return Font(font as CTFont) }
        return .system(size: scaled, weight: .semibold, design: .serif)
        #else
        return .system(size: size, weight: .semibold, design: .serif)
        #endif
    }

    /// Amiri for the few Arabic words.
    static func arabic(_ size: CGFloat) -> Font { .custom("AmiriQuran-Regular", size: size) }
}

#if canImport(UIKit)
extension Font.TextStyle {
    var uiStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
}
#endif
