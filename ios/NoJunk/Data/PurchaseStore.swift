import Foundation
import Observation
import StoreKit

/// ZeroJunk Lifetime: a one-time purchase (non-consumable in-app purchase) that unlocks
/// unlimited History. Without it, History shows the newest `HistoryAccess.freeLimit` products;
/// older ones are kept on the phone, so they all come back the moment the user buys.
///
/// Apple handles the payment, receipts and refunds. Nothing about purchases is sent to ZeroJunk.
@MainActor
@Observable
final class PurchaseStore {
    static let lifetimeID = "co.zerojunk.app.lifetime"

    enum State: Equatable {
        case idle
        case purchasing
        case pending          // waiting for approval, e.g. Ask to Buy
        case failed(String)
    }

    /// The App Store product, once loaded (nil offline or before it's set up in App Store Connect).
    private(set) var lifetime: StoreKit.Product?
    private(set) var hasLifetime: Bool
    var state: State = .idle
    private(set) var loadFailed = false

    private let defaults: UserDefaults
    private var updates: Task<Void, Never>?
    private let cacheKey = "purchases.lifetime"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Remembered so History opens unlocked offline; checked against StoreKit on every launch.
        hasLifetime = defaults.bool(forKey: cacheKey)
        #if DEBUG
        if defaults.object(forKey: "debugLifetime") != nil { hasLifetime = defaults.bool(forKey: "debugLifetime") }
        #endif
    }

    /// Loads the product, checks what the user owns and listens for purchases made elsewhere
    /// (another device, Ask to Buy approval, refunds).
    func start() async {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
        await loadProduct()
        await refreshEntitlements()
    }

    func loadProduct() async {
        do {
            lifetime = try await StoreKit.Product.products(for: [Self.lifetimeID]).first
            loadFailed = lifetime == nil
        } catch {
            loadFailed = true
        }
    }

    func refreshEntitlements() async {
        #if DEBUG
        if defaults.object(forKey: "debugLifetime") != nil { return }
        #endif
        var owned = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.productID == Self.lifetimeID, transaction.revocationDate == nil {
                owned = true
            }
        }
        setOwned(owned)
    }

    func buy() async {
        guard let lifetime, state != .purchasing else { return }
        state = .purchasing
        do {
            switch try await lifetime.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                setOwned(true)
                state = .idle
            case .success(.unverified):
                state = .failed("The App Store couldn't verify this purchase. Try Restore purchases.")
            case .pending:
                state = .pending
            case .userCancelled:
                state = .idle
            @unknown default:
                state = .idle
            }
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Asks the App Store for the user's purchases again (Apple requires a Restore button).
    func restore() async {
        state = .purchasing
        try? await AppStore.sync()
        await refreshEntitlements()
        state = hasLifetime ? .idle : .failed("No ZeroJunk Lifetime purchase was found for this Apple Account.")
    }

    private func setOwned(_ owned: Bool) {
        hasLifetime = owned
        defaults.set(owned, forKey: cacheKey)
    }
}

/// What History shows with and without Lifetime.
enum HistoryAccess {
    /// Free History keeps showing the newest 20 products.
    static let freeLimit = 20

    /// Entries are newest first. Returns the ones to show and how many older ones are locked.
    static func split<T>(_ entries: [T], unlocked: Bool, limit: Int = freeLimit) -> (visible: [T], locked: Int) {
        guard !unlocked, entries.count > limit else { return (entries, 0) }
        return (Array(entries.prefix(limit)), entries.count - limit)
    }
}
