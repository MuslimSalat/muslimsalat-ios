import SwiftUI
import StoreKit
import MuslimSalatUI

/// SPEC §8: optional tips. Reached only from Settings, About.
struct SupportView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let tips = model.tips
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "heart.fill").font(.system(size: 68)).foregroundStyle(Theme.gold).accessibilityHidden(true)
                Text("Support MuslimSalat").font(.serif(28, relativeTo: .title)).accessibilityAddTraits(.isHeader)
                Text("MuslimSalat is free, with no ads, and we hope to keep it that way.")
                Text("If it helps you pray on time, you can optionally support its upkeep and improvement.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                switch tips.message {
                case .thanks: NoteBox(icon: "checkmark", kind: .ok, text: String(localized: "Thank you for your support."))
                case .pending: NoteBox(icon: "clock", text: String(localized: "Waiting for approval of your purchase. There is nothing more to do."))
                case .failed: NoteBox(icon: "exclamationmark.triangle", kind: .warn, text: String(localized: "The purchase did not go through. You have not been charged."))
                case nil: EmptyView()
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(Array(zip(Config.tipProductIDs, Config.tipListPrices)), id: \.0) { id, listPrice in
                        button(id, listPrice: listPrice)
                    }
                }
                Text("Your support is entirely optional. Every feature stays free whether or not you contribute.")
                    .font(.footnote).foregroundStyle(Theme.muted)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.ink)
            .padding(22)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { tips.message = nil }
    }

    @ViewBuilder
    private func button(_ id: String, listPrice: String) -> some View {
        let product = model.tips.products[id]
        let active = product != nil || model.tips.preview
        Button {
            Task { await model.tips.buy(id) }
        } label: {
            Group {
                if model.tips.buying == id { ProgressView() }
                else { Text(product?.displayPrice ?? listPrice).font(.title3.bold()) }
            }
            .frame(maxWidth: .infinity, minHeight: 60)
            .foregroundStyle(active ? Theme.goldText : Theme.dim)
            .background(active ? Theme.goldSoft : .clear, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .strokeBorder(active ? Theme.goldLine : Theme.line, style: StrokeStyle(lineWidth: 1, dash: active ? [] : [5])))
        }
        .buttonStyle(.plain)
        .disabled(!active || model.tips.buying != nil)
        .accessibilityIdentifier(id)
    }
}
