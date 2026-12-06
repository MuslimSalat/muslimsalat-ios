import Foundation

/// The six moments of a day, in order. Sunrise marks the end of Fajr and never has an adhan.
public enum Prayer: String, Codable, CaseIterable, Sendable, Identifiable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha

    public var id: String { rawValue }
    /// The five that are prayers.
    public static let five: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    public var isPrayer: Bool { self != .sunrise }
}

/// How one prayer calls.
public enum AlertMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case adhan, chime, vibrate, silent, off
    public var id: String { rawValue }

    /// Sunrise never has an adhan: only a silent notice, or nothing.
    public static func allowed(for prayer: Prayer) -> [AlertMode] {
        prayer == .sunrise ? [.silent, .off] : AlertMode.allCases
    }
}

/// `automatic` sends no `asr` to the server, so the local mosque's own Asr is used.
public enum AsrChoice: String, Codable, CaseIterable, Sendable, Identifiable {
    case automatic, standard, hanafi
    public var id: String { rawValue }

    public var queryValue: String? {
        switch self {
        case .automatic: nil
        case .standard: "shafi"
        case .hanafi: "hanafi"
        }
    }
}
