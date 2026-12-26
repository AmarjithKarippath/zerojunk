import Foundation
import Testing
@testable import NoJunk

@Suite("Impact tracking")
@MainActor
struct ImpactTrackerTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func product(_ barcode: String, _ categories: [String]) -> Product {
        Product(barcode: barcode, name: "Product \(barcode)", categoryTags: categories)
    }

    func result(_ verdict: Verdict) -> ScoreResult {
        let score = verdict == .good ? 80 : verdict == .bad ? 50 : 20
        return ScoreResult(score: score, verdict: verdict, components: [], concerns: [], positives: [],
                           capReason: nil, dataNotes: [], isReliable: true)
    }

    /// A tracker with its own defaults, pointed at a closed local port so tests never reach the real API.
    func tracker(_ consent: ImpactTracker.Consent = .granted) -> ImpactTracker {
        let defaults = UserDefaults(suiteName: "impact-tests-\(UUID().uuidString)")!
        let t = ImpactTracker(defaults: defaults, baseURL: URL(string: "http://127.0.0.1:9/api/v1/")!)
        t.consent = consent
        return t
    }

    let cereal = ["en:plant-based-foods-and-beverages", "en:breakfasts", "en:cereals", "en:breakfast-cereals"]
    let crisps = ["en:plant-based-foods-and-beverages", "en:snacks", "en:salty-snacks", "en:crisps"]

    @Test func goodBuyInSameCategorySoonAfterPutBackIsASwap() {
        let put = ImpactTracker.PutBack(barcode: "111", name: "Choco Hoops", categories: cereal, at: start)
        let match = ImpactTracker.swapMatch(for: product("222", cereal), verdict: .good, at: start + 600, among: [put])
        #expect(match == put)
    }

    @Test func notASwapWhenTooLateBadOrUnrelated() {
        let put = ImpactTracker.PutBack(barcode: "111", name: "Choco Hoops", categories: cereal, at: start)
        #expect(ImpactTracker.swapMatch(for: product("222", cereal), verdict: .good, at: start + 31 * 60, among: [put]) == nil)
        #expect(ImpactTracker.swapMatch(for: product("222", cereal), verdict: .bad, at: start + 60, among: [put]) == nil)
        // Only the catch-all "plant-based foods" tag in common: not a like-for-like swap.
        #expect(ImpactTracker.swapMatch(for: product("333", crisps), verdict: .good, at: start + 60, among: [put]) == nil)
        // Buying the very product you put back is not a swap.
        #expect(ImpactTracker.swapMatch(for: product("111", cereal), verdict: .good, at: start + 60, among: [put]) == nil)
    }

    @Test func picksTheMostRecentMatchingPutBack() {
        let older = ImpactTracker.PutBack(barcode: "1", name: "A", categories: cereal, at: start)
        let newer = ImpactTracker.PutBack(barcode: "2", name: "B", categories: cereal, at: start + 300)
        #expect(ImpactTracker.swapMatch(for: product("9", cereal), verdict: .good, at: start + 600, among: [older, newer]) == newer)
    }

    @Test func recordsPutBackBoughtAndSwapOnlyOnce() {
        let t = tracker()
        t.putBack(product("111", cereal), result(.ugly), at: start)
        let replaced = t.bought(product("222", cereal), result(.good), at: start + 120)
        #expect(replaced?.barcode == "111")
        #expect(t.pending.map(\.type) == [.putBack, .bought, .swap])
        #expect(t.pending.last?.fromBarcode == "111")
        // A second Good buy can't use the same put back again.
        #expect(t.bought(product("333", cereal), result(.good), at: start + 180) == nil)
    }

    @Test func asksRightAfterTheFirstPutBackAndCountsItOnYes() {
        let t = tracker(.unknown)
        t.scanned(product("111", cereal), result(.ugly), at: start)
        #expect(t.consentMoment == nil) // just looking: don't interrupt yet
        t.putBack(product("111", cereal), result(.ugly), at: start)
        #expect(t.consentMoment == .putBack("Product 111"))
        #expect(t.pending.isEmpty) // held in memory only, nothing queued to send
        t.consent = .granted
        #expect(t.consentMoment == nil)
        #expect(t.pending.map(\.type) == [.scan, .putBack])
    }

    @Test func noThrowsAwayWhatWasHeld() {
        let t = tracker(.unknown)
        t.bought(product("222", cereal), result(.good), at: start)
        #expect(t.consentMoment == .boughtGood("Product 222"))
        t.consent = .denied
        #expect(t.consentMoment == nil && t.pending.isEmpty)
        t.consent = .granted // turning it on later doesn't bring old events back
        #expect(t.pending.isEmpty)
    }

    @Test func asksAfterThreeLookupsIfNothingWasTapped() {
        let t = tracker(.unknown)
        t.scanned(product("1", cereal), result(.bad), at: start)
        t.scanned(product("2", cereal), result(.bad), at: start)
        #expect(t.consentMoment == nil)
        t.scanned(product("3", cereal), result(.bad), at: start)
        #expect(t.consentMoment == .scans)
    }

    @Test func neverAsksOnceAnswered() {
        let t = tracker(.denied)
        t.putBack(product("111", cereal), result(.ugly), at: start)
        #expect(t.consentMoment == nil)
    }

    @Test func sendsNothingWithoutConsent() {
        for consent in [ImpactTracker.Consent.unknown, .denied] {
            let t = tracker(consent)
            t.scanned(product("111", cereal), result(.ugly), at: start)
            t.putBack(product("111", cereal), result(.ugly), at: start)
            // The swap moment still works on the phone, but nothing is queued to send.
            #expect(t.bought(product("222", cereal), result(.good), at: start + 60) != nil)
            #expect(t.pending.isEmpty)
        }
    }

    @Test func notFoundBarcodesAreQueuedWithJustTheBarcode() throws {
        let t = tracker()
        t.notFound(barcode: "5012345678900", at: start)
        let event = try #require(t.pending.first)
        #expect(event.type == .notFound && event.product.barcode == "5012345678900")
        #expect(event.product.score == nil && event.product.verdict == nil)
        let json = try #require(String(data: JSONEncoder().encode(event), encoding: .utf8))
        #expect(json.contains(#""type":"not_found""#))
        // Not sent without consent.
        let off = tracker(.denied)
        off.notFound(barcode: "5012345678900", at: start)
        #expect(off.pending.isEmpty)
    }

        @Test func turningSharingOffDropsTheQueue() {
        let t = tracker()
        t.scanned(product("111", cereal), result(.ugly), at: start)
        #expect(t.pending.count == 1)
        t.consent = .denied
        #expect(t.pending.isEmpty)
    }

    @Test func queueAndInstallIDSurviveARestart() {
        let defaults = UserDefaults(suiteName: "impact-tests-\(UUID().uuidString)")!
        let url = URL(string: "http://127.0.0.1:9/api/v1/")!
        let first = ImpactTracker(defaults: defaults, baseURL: url)
        first.consent = .granted
        first.scanned(product("111", cereal), result(.bad), at: start)
        let second = ImpactTracker(defaults: defaults, baseURL: url)
        #expect(second.consent == .granted)
        #expect(second.installID == first.installID)
        #expect(second.pending == first.pending)
    }

    @Test func eventsEncodeTheWayTheServerExpects() throws {
        let t = tracker()
        t.putBack(product("5000159407236", cereal), result(.ugly), at: start)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let json = try #require(String(data: encoder.encode(t.pending[0]), encoding: .utf8))
        #expect(json.contains(#""type":"put_back""#))
        #expect(json.contains(#""verdict":"ugly""#))
        #expect(json.contains(#""barcode":"5000159407236""#))
        #expect(json.contains(#""at":"2027-01-15T08:00:00Z""#))
    }
}
