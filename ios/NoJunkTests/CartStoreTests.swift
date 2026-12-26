import Foundation
import Testing
@testable import NoJunk

@Suite("Cart history")
@MainActor
struct CartStoreTests {
    /// Fixed Gregorian calendar in UTC so month boundaries don't depend on the test machine.
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func entry(_ verdict: Verdict, _ at: Date, barcode: String = "123") -> CartEntry {
        let score = verdict == .good ? 80 : verdict == .bad ? 50 : 20
        return CartEntry(barcode: barcode, name: "Product", brand: nil, score: score, verdict: verdict, addedAt: at)
    }

    func freshStore() -> CartStore {
        let suite = "cart-tests-\(UUID().uuidString)"
        return CartStore(defaults: UserDefaults(suiteName: suite)!)
    }

    @Test func countsThisMonthAndLastMonthSeparately() {
        let entries = [
            entry(.good, date(2026, 12, 1, 0)), entry(.good, date(2026, 12, 20)), entry(.ugly, date(2026, 12, 23)),
            entry(.good, date(2026, 11, 30, 23)), entry(.ugly, date(2026, 11, 2)), entry(.ugly, date(2026, 11, 15)),
            entry(.bad, date(2026, 10, 31)), // two months ago: ignored
        ]
        let s = MonthlySummary(entries: entries, now: date(2026, 12, 24), calendar: calendar)
        #expect(s.count(.good) == 2 && s.count(.bad) == 0 && s.count(.ugly) == 1)
        #expect(s.lastCount(.good) == 1 && s.lastCount(.ugly) == 2 && s.lastCount(.bad) == 0)
        #expect(s.total == 3 && s.lastTotal == 3)
        #expect(s.change(.good) == 1 && s.change(.ugly) == -1 && s.change(.bad) == 0)
    }

    @Test func goodShareChangeInPercentagePoints() {
        // Last month 1 of 4 Good (25%), this month 3 of 4 Good (75%): +50 points.
        let entries = [
            entry(.good, date(2026, 12, 2)), entry(.good, date(2026, 12, 3)), entry(.good, date(2026, 12, 4)), entry(.ugly, date(2026, 12, 5)),
            entry(.good, date(2026, 11, 2)), entry(.ugly, date(2026, 11, 3)), entry(.ugly, date(2026, 11, 4)), entry(.bad, date(2026, 11, 5)),
        ]
        let s = MonthlySummary(entries: entries, now: date(2026, 12, 24), calendar: calendar)
        #expect(s.goodShareChange == 50)
        #expect(s.headline == "75% Good this month, up 50 points on last month.")
    }

    @Test func januaryComparesWithDecember() {
        let entries = [entry(.bad, date(2027, 1, 3)), entry(.good, date(2026, 12, 31, 23))]
        let s = MonthlySummary(entries: entries, now: date(2027, 1, 10), calendar: calendar)
        #expect(s.count(.bad) == 1 && s.lastCount(.good) == 1)
    }

    @Test func headlinesForEmptyAndFirstMonths() {
        let empty = MonthlySummary(entries: [], now: date(2026, 12, 24), calendar: calendar)
        #expect(empty.total == 0 && empty.headline == "Add products to your cart to see your month.")
        let first = MonthlySummary(entries: [entry(.good, date(2026, 12, 2)), entry(.ugly, date(2026, 12, 3))],
                                   now: date(2026, 12, 24), calendar: calendar)
        #expect(!first.hasLastMonth && first.headline == "50% of your cart is Good this month.")
        let quiet = MonthlySummary(entries: [entry(.good, date(2026, 11, 2))], now: date(2026, 12, 24), calendar: calendar)
        #expect(quiet.headline == "Nothing added yet this month. Last month you added 1.")
    }

    @Test func addingTheSameProductTwiceCountsTwice() {
        let store = freshStore()
        store.add(entry(.good, date(2026, 12, 2), barcode: "1"))
        store.add(entry(.good, date(2026, 12, 3), barcode: "1"))
        #expect(store.entries.count == 2)
        #expect(store.summary(now: date(2026, 12, 24), calendar: calendar).count(.good) == 2)
    }

    @Test func keepsNewestFirstAndPersists() {
        let suite = "cart-tests-\(UUID().uuidString)"
        let store = CartStore(defaults: UserDefaults(suiteName: suite)!)
        let old = entry(.ugly, date(2026, 11, 2)), new = entry(.good, date(2026, 12, 2))
        store.add(new)
        store.add(old)
        #expect(store.entries.map(\.id) == [new.id, old.id])
        let reloaded = CartStore(defaults: UserDefaults(suiteName: suite)!)
        #expect(reloaded.entries.map(\.id) == [new.id, old.id])
        reloaded.delete(ids: [new.id])
        #expect(CartStore(defaults: UserDefaults(suiteName: suite)!).entries.map(\.id) == [old.id])
        reloaded.clear()
        #expect(CartStore(defaults: UserDefaults(suiteName: suite)!).entries.isEmpty)
    }
}
