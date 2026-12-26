import Foundation
import StoreKitTest
import Testing
@testable import NoJunk

@Suite("ZeroJunk Lifetime", .serialized)
@MainActor
struct LifetimeTests {
    @Test func freeHistoryShowsTheNewest20() {
        let entries = Array(0..<27)
        let free = HistoryAccess.split(entries, unlocked: false)
        #expect(free.visible == Array(0..<20))
        #expect(free.locked == 7)

        let paid = HistoryAccess.split(entries, unlocked: true)
        #expect(paid.visible.count == 27 && paid.locked == 0)

        let few = HistoryAccess.split(Array(0..<20), unlocked: false)
        #expect(few.visible.count == 20 && few.locked == 0)
    }

    @Test func buyingUnlocksAndIsRemembered() async throws {
        let url = try #require(Bundle(for: BundleToken.self).url(forResource: "ZeroJunk", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.clearTransactions()
        session.disableDialogs = true

        let defaults = UserDefaults(suiteName: "lifetime-tests-\(UUID().uuidString)")!
        let store = PurchaseStore(defaults: defaults)
        await store.loadProduct()
        let product = try #require(store.lifetime)
        #expect(product.id == PurchaseStore.lifetimeID)
        #expect(product.type == .nonConsumable)
        #expect(product.price == Decimal(string: "29.99"))

        await store.refreshEntitlements()
        #expect(!store.hasLifetime)

        await store.buy()
        #expect(store.hasLifetime)
        #expect(store.state == .idle)

        // A new launch remembers it before StoreKit answers, and StoreKit agrees.
        let relaunched = PurchaseStore(defaults: defaults)
        #expect(relaunched.hasLifetime)
        await relaunched.refreshEntitlements()
        #expect(relaunched.hasLifetime)

        // A refund takes it away again.
        try session.refundTransaction(identifier: UInt(session.allTransactions().first!.identifier))
        try await Task.sleep(for: .milliseconds(300))
        await relaunched.refreshEntitlements()
        #expect(!relaunched.hasLifetime)
        session.clearTransactions()
    }
}

private final class BundleToken {}
