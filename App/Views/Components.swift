import SwiftUI
import MuslimSalatUI

struct GoldButton: ButtonStyle {
    var height: CGFloat = 52
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.onGold)
            .frame(maxWidth: .infinity, minHeight: height)
            .padding(.horizontal, 16)
            .background(Theme.gold, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct PlainCapsuleButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 16)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.line))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct TextButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.goldText)
            .frame(maxWidth: .infinity, minHeight: 44)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

enum NoteKind {
    case gold, warn, ok
    var background: Color {
        switch self {
        case .gold: Theme.goldSoft
        case .warn: Theme.warnBackground
        case .ok: Theme.okBackground
        }
    }
    var foreground: Color {
        switch self {
        case .gold: Theme.ink
        case .warn: Theme.warn
        case .ok: Theme.ok
        }
    }
}

/// A short boxed message with, at most, two ways out.
struct NoteBox<Actions: View>: View {
    var icon: String
    var kind: NoteKind = .gold
    var title: String?
    var text: String
    @ViewBuilder var actions: Actions

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.body).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                if let title { Text(title).font(.subheadline.bold()) }
                Text(text).font(.footnote).fixedSize(horizontal: false, vertical: true)
                actions
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(kind.foreground)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(kind.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

extension NoteBox where Actions == EmptyView {
    init(icon: String, kind: NoteKind = .gold, title: String? = nil, text: String) {
        self.init(icon: icon, kind: kind, title: title, text: text) { EmptyView() }
    }
}

/// The small outlined buttons inside a note.
struct NoteButton: ButtonStyle {
    var filled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .foregroundStyle(filled ? AnyShapeStyle(Theme.onGold) : AnyShapeStyle(.foreground))
            .background(filled ? Theme.gold : .clear, in: Capsule())
            .overlay(Capsule().strokeBorder(filled ? Theme.gold : Color.primary.opacity(0.35)))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    /// Grouped lists on the app's background.
    func themedList() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }

    /// A readable column on wide screens.
    func readableWidth(_ width: CGFloat = 640) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }
}

/// A list row: title, a quiet second line, and a value on the right.
struct RowLabel: View {
    var title: String
    var subtitle: String?
    var value: String?
    var icon: String?

    var body: some View {
        HStack(spacing: 10) {
            if let icon { Image(systemName: icon).foregroundStyle(Theme.goldText).frame(width: 26).accessibilityHidden(true) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(Theme.ink)
                if let subtitle { Text(subtitle).font(.caption).foregroundStyle(Theme.muted) }
            }
            Spacer(minLength: 8)
            if let value { Text(value).foregroundStyle(Theme.muted).multilineTextAlignment(.trailing) }
        }
    }
}

/// A row that is one of several choices.
struct ChoiceRow: View {
    var title: String
    var subtitle: String?
    var icon: String?
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                RowLabel(title: title, subtitle: subtitle, icon: icon)
                if selected { Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(Theme.goldText) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
