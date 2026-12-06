import Observation
import StoreKit

/// Optional tips (SPEC §8). They unlock nothing.
@MainActor @Observable
final class TipStore {
    enum Message: Equatable { case thanks, pending, failed }

    /// Keyed by product id: a button is bound to its id, never to a position.
    private(set) var products: [String: Product] = [:]
    private(set) var loaded = false
    private(set) var buying: String?
    var message: Message?
    @ObservationIgnored private var listener: Task<Void, Never>?

    /// Debug builds only: MS_TIPS_PREVIEW=1 shows the tip screen without products, for store screenshots.
    let preview: Bool = {
        #if DEBUG
        ProcessInfo.processInfo.environment["MS_TIPS_PREVIEW"] == "1"
        #else
        false
        #endif
    }()

    /// The section is shown only if the App Store returned at least one product.
    var isAvailable: Bool { Config.supportEnabled && (!products.isEmpty || preview) }

    /// Finishes every transaction, including ones approved later (Ask to Buy) or interrupted.
    func start() {
        guard Config.supportEnabled, listener == nil else { return }
        listener = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.finish(result, thank: true)
            }
        }
        Task {
            for await result in Transaction.unfinished { await finish(result, thank: false) }
            await load()
        }
    }

    func load() async {
        guard Config.supportEnabled else { return }
        if let found = try? await Product.products(for: Config.tipProductIDs) {
            products = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
        }
        loaded = true
    }

    func buy(_ id: String) async {
        guard let product = products[id], buying == nil else { return }
        buying = id
        message = nil
        defer { buying = nil }
        do {
            switch try await product.purchase() {
            case .success(let result): await finish(result, thank: true)
            case .pending: message = .pending
            case .userCancelled: break
            @unknown default: break
            }
        } catch StoreKitError.userCancelled {
        } catch {
            message = .failed
        }
    }

    private func finish(_ result: VerificationResult<Transaction>, thank: Bool) async {
        switch result {
        case .verified(let transaction):
            await transaction.finish()
            if thank, transaction.revocationDate == nil { message = .thanks }
        case .unverified(let transaction, _):
            await transaction.finish()
            if thank { message = .failed }
        }
    }
}
