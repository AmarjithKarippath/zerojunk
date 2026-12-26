import SwiftUI

@main
struct NoJunkApp: App {
    @State private var cart = CartStore()
    @State private var router = AppRouter()
    @State private var impact = ImpactTracker()
    @State private var userProducts = UserProductStore()
    @State private var purchases = PurchaseStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(cart)
                .environment(router)
                .environment(impact)
                .environment(userProducts)
                .environment(purchases)
                .task { await purchases.start() }
                .task {
                    #if DEBUG
                    if Screenshot.seedCart { cart.seedDemo() }
                    await ShareCardPreviews.exportIfAsked()
                    #endif
                }
                .tint(Theme.brand)
                .task { await impact.flush() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background { Task { await impact.flush() } }
                }
        }
    }
}

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(ImpactTracker.self) private var impact
    @Environment(CartStore.self) private var cart
    @State private var askConsent = false
    @State private var showNudge = false

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            ScanTab()
                .tabItem { Label("Scan", systemImage: "barcode.viewfinder") }
                .tag(AppRouter.Tab.scan)
            HistoryTab()
                .tabItem { Label("History", systemImage: "cart") }
                .tag(AppRouter.Tab.history)
        }
        .overlay(alignment: .bottom) {
            if showNudge, case .putBacks(let count) = impact.shareNudge {
                ShareNudgeToast(count: count, card: { .month(impact.monthStats(cart.summary())) }) {
                    withAnimation(.snappy) { showNudge = false }
                    impact.shareNudge = nil
                }
                .padding(.bottom, 58) // above the tab bar
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .task(id: impact.shareNudge) {
            // Once, after the third put back, when the scanner has opened and no other sheet is up.
            guard impact.shareNudge != nil, !Screenshot.isActive else { return }
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled, !askConsent, impact.consentMoment == nil else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { showNudge = true }
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { showNudge = false }
            impact.shareNudge = nil
        }
        .sheet(isPresented: $askConsent) { ConsentSheet(moment: impact.consentMoment) }
        .task(id: impact.consentMoment) {
            // Asked right after the first Put back or Bought, once its animation has played.
            guard impact.consentMoment != nil, impact.consent == .unknown, !Screenshot.isActive else { return }
            try? await Task.sleep(for: .milliseconds(1100))
            guard !Task.isCancelled else { return }
            askConsent = true
        }
    }
}

/// Debug-only launch options for taking App Store and website screenshots, e.g.
/// `simctl launch <device> co.zerojunk.app -screenshotBarcode 3017620422003 -screenshotScroll nutrition`.
enum Screenshot {
    #if DEBUG
    static let barcode = UserDefaults.standard.string(forKey: "screenshotBarcode")
    static let scrollTarget = UserDefaults.standard.string(forKey: "screenshotScroll")
    static let startTab: AppRouter.Tab = UserDefaults.standard.string(forKey: "screenshotTab") == "history" ? .history : .scan
    static let seedCart = UserDefaults.standard.bool(forKey: "screenshotSeedCart")
    static let isActive = barcode != nil || scrollTarget != nil || seedCart || startTab != .scan
    #else
    static let isActive = false
    static let barcode: String? = nil
    static let scrollTarget: String? = nil
    static let startTab: AppRouter.Tab = .scan
    #endif
}
