import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The website's colours (SPEC §5), as approved in the design.
public enum Theme {
    public static let background = dynamic(light: 0xFBFAF6, dark: 0x10172E)
    public static let card = dynamic(light: 0xFFFFFF, dark: 0x1A2341)
    public static let card2 = dynamic(light: 0xF4F1E9, dark: 0x222C4F)
    public static let line = dynamic(light: 0xE7E2D6, dark: 0x2E395F)
    public static let ink = dynamic(light: 0x1F1D18, dark: 0xF3F1EA)
    public static let muted = dynamic(light: 0x5E5A50, dark: 0xAEB6C8)
    public static let dim = dynamic(light: 0x737066, dark: 0x8E97B2)
    public static let gold = dynamic(light: 0xB8860B, dark: 0xE8B83A)
    public static let goldText = dynamic(light: 0x7A5A0C, dark: 0xE8B83A)
    public static let goldSoft = dynamic(light: 0xFBF3DE, dark: 0x322B14)
    public static let goldLine = dynamic(light: 0xE4C56E, dark: 0x6B5520)
    public static let ok = dynamic(light: 0x1E5A2B, dark: 0x9BD3AA)
    public static let okBackground = dynamic(light: 0xEAF4EC, dark: 0x173323)
    public static let warn = dynamic(light: 0x6A4C05, dark: 0xFFDB8A)
    public static let warnBackground = dynamic(light: 0xFBF0D2, dark: 0x3A2C0E)
    public static let onGold = dynamic(light: 0x1A1400, dark: 0x1A1400)

    /// The night the Qibla dial and the adhan sit on, in both themes.
    public static let night = RadialGradient(colors: [Color(hex: 0x25306A), Color(hex: 0x0A0F22)], center: .init(x: 0.5, y: 0.45), startRadius: 0, endRadius: 520)

    public static let cornerRadius: CGFloat = 16

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        #if os(iOS)
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
        #else
        Color(hex: dark)
        #endif
    }
}

public extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

#if canImport(UIKit)
public extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}
#endif

public extension View {
    /// A card: 16 pt corners and a hairline.
    func card(_ fill: Color = Theme.card, stroke: Color = Theme.line) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).strokeBorder(stroke, lineWidth: 1))
    }
}
