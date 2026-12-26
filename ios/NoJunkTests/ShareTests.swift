import Foundation
import Testing
@testable import NoJunk

@Suite("Sharing")
@MainActor
struct ShareTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func result(_ score: Int, concerns: [Finding] = [], positives: [Finding] = []) -> ScoreResult {
        ScoreResult(score: score, verdict: Verdict(score: score), components: [], concerns: concerns, positives: positives,
                    capReason: nil, dataNotes: [], isReliable: true)
    }

    func tracker(_ consent: ImpactTracker.Consent = .granted) -> ImpactTracker {
        let defaults = UserDefaults(suiteName: "share-tests-\(UUID().uuidString)")!
        let t = ImpactTracker(defaults: defaults, baseURL: URL(string: "http://127.0.0.1:9/api/v1/")!)
        t.consent = consent
        return t
    }

    let cereal = Product(barcode: "0016000275287", name: "Honey Hoops", brand: "Brand A", categoryTags: ["en:breakfast-cereals"])
    let oats = Product(barcode: "5099999000017", name: "Jumbo Oats", brand: "Brand B", categoryTags: ["en:breakfast-cereals"])

    @Test func warningNamesWorstConcernsFirstAndTheBetterPick() {
        let concerns = [
            Finding(title: "Palm oil", detail: "", kind: .concern(.limited)),
            Finding(title: "High in sugar", detail: "", kind: .concern(.high)),
            Finding(title: "Ultra-processed", detail: "", kind: .concern(.moderate)),
            Finding(title: "Artificial flavours", detail: "", kind: .concern(.limited)),
        ]
        let junk = result(43, concerns: concerns)
        #expect(ShareText.highlights(junk).map(\.title) == ["High in sugar", "Ultra-processed", "Palm oil"])

        let better = Alternative(product: oats, result: result(95))
        let content = ShareText.product(cereal, junk, alternative: better)
        #expect(content.kind == .warn)
        #expect(content.message.hasPrefix("Heads up: Honey Hoops by Brand A scores 43/100 on ZeroJunk (Bad)."))
        #expect(content.message.contains("Watch out for: High in sugar, Ultra-processed, Palm oil."))
        #expect(content.message.contains("Better pick: Jumbo Oats by Brand B (95/100)."))
        #expect(content.message.hasSuffix("https://www.zerojunk.co/?ref=share-warn#waitlist"))
    }

    @Test func brandIsLeftOutWhenTheNameAlreadySaysIt() {
        #expect(ShareText.by("Cheerios", name: "Cheerios") == "")
        #expect(ShareText.by("cheerios", name: "Honey Nut Cheerios") == "")
        #expect(ShareText.by("Quaker", name: "Rolled Oats") == " by Quaker")
        #expect(ShareText.by(nil, name: "Oats") == "")
    }

    @Test func goodResultIsARecommendation() {
        let good = result(95, positives: [Finding(title: "High in fibre", detail: "", kind: .positive)])
        let content = ShareText.product(oats, good, alternative: nil)
        #expect(content.kind == .recommend)
        #expect(content.message.hasPrefix("Found a good one: Jumbo Oats by Brand B scores 95/100 on ZeroJunk (Good)."))
        #expect(content.message.contains("Why: High in fibre."))
        #expect(content.message.contains("ref=share-recommend"))
    }

    @Test func swapAndMonthMessages() {
        let old = ImpactTracker.PutBack(barcode: cereal.barcode, name: cereal.name, categories: [], at: start, score: 43)
        let swap = ShareText.swap(from: old, to: oats, result(95))
        #expect(swap.message.hasPrefix("I swapped Honey Hoops (43/100) for Jumbo Oats (95/100) today with ZeroJunk."))

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let december = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1))!
        let stats = MonthStats(month: december, good: 9, bad: 3, ugly: 1, putBacks: 14, swaps: 1)
        #expect(stats.goodPercent == 69)
        let month = ShareText.month(stats).message
        #expect(month.contains("14 junk products left on the shelf, 1 healthier swap and 69% of my shop rated Good."))

        let quiet = ShareText.month(MonthStats(month: december, good: 0, bad: 0, ugly: 0, putBacks: 0, swaps: 0)).message
        #expect(quiet.contains("just getting started"))
    }

    @Test func channelNamesFromActivityTypes() {
        #expect(ShareChannel.name(for: "net.whatsapp.WhatsApp.ShareExtension") == "whatsapp")
        #expect(ShareChannel.name(for: "com.apple.UIKit.activity.Message") == "messages")
        #expect(ShareChannel.name(for: "com.apple.UIKit.activity.SaveToCameraRoll") == "save_image")
        #expect(ShareChannel.name(for: "com.burbn.instagram.shareextension") == "instagram")
        #expect(ShareChannel.name(for: "com.example.unknown") == "other")
        #expect(ShareChannel.name(for: nil) == "other")
    }

    @Test func thirdPutBackNudgesOnceAndMonthCountsAreLocal() {
        let t = tracker(.denied) // counted on the phone even without Share stats
        let junk = result(30)
        t.putBack(cereal, junk, at: start)
        t.putBack(cereal, junk, at: start + 60)
        #expect(t.shareNudge == nil)
        t.putBack(cereal, junk, at: start + 120)
        #expect(t.shareNudge == .putBacks(3))
        t.shareNudge = nil
        t.putBack(cereal, junk, at: start + 180)
        #expect(t.shareNudge == nil)
        #expect(t.localCount(.putBack, inMonthOf: start) == 4)
        #expect(t.pending.isEmpty)
    }

    @Test func firstSwapNudgeOnlyOnce() {
        let t = tracker()
        #expect(t.takeFirstSwapNudge())
        #expect(!t.takeFirstSwapNudge())
    }

    @Test func shareEventsFollowConsent() {
        let off = tracker(.denied)
        off.shared(.month, channel: "whatsapp")
        #expect(off.pending.isEmpty)

        let on = tracker()
        on.shared(.month, channel: "instagram")
        on.shared(.warn, channel: "messages", product: cereal, result: result(43))
        #expect(on.pending.map(\.type) == [.share, .share])
        #expect(on.pending[0].card == "month" && on.pending[0].product.barcode == "")
        #expect(on.pending[1].card == "warn" && on.pending[1].channel == "messages" && on.pending[1].product.score == 43)

        let json = String(data: try! JSONEncoder().encode(on.pending[1]), encoding: .utf8)!
        #expect(json.contains("\"type\":\"share\""))
        #expect(json.contains("\"card\":\"warn\""))
    }
}
