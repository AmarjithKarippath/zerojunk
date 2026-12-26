import Foundation
import Observation

/// One product the user added to their cart. Adding the same product twice makes two entries,
/// so the monthly totals count what was actually bought or eaten.
struct CartEntry: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var barcode: String
    var name: String
    var brand: String?
    var score: Int
    var verdict: Verdict
    var addedAt: Date
}

/// Cart history, kept on this iPhone only (UserDefaults). Newest first.
@MainActor
@Observable
final class CartStore {
    private(set) var entries: [CartEntry] = []

    private let defaults: UserDefaults
    private let key = "cartHistory.v1"
    private let limit = 5000

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let saved = try? JSONDecoder().decode([CartEntry].self, from: data) {
            entries = saved.sorted { $0.addedAt > $1.addedAt }
        }
        defaults.removeObject(forKey: "scanHistory.v1") // the old scan-only history
    }

    @discardableResult
    func add(_ product: Product, result: ScoreResult, at date: Date = .now) -> CartEntry {
        let entry = CartEntry(barcode: product.barcode, name: product.name, brand: product.brand,
                              score: result.score, verdict: result.verdict, addedAt: date)
        add(entry)
        return entry
    }

    func add(_ entry: CartEntry) {
        entries.insert(entry, at: entries.firstIndex { $0.addedAt <= entry.addedAt } ?? entries.endIndex)
        if entries.count > limit { entries.removeLast(entries.count - limit) }
        save()
    }

    func delete(ids: Set<CartEntry.ID>) {
        entries.removeAll { ids.contains($0.id) }
        save()
    }

    func clear() {
        entries.removeAll()
        save()
    }

    func summary(now: Date = .now, calendar: Calendar = .current) -> MonthlySummary {
        MonthlySummary(entries: entries, now: now, calendar: calendar)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) { defaults.set(data, forKey: key) }
    }
}

/// Good / Bad / Ugly counts for the current calendar month, compared with last month.
struct MonthlySummary: Equatable, Sendable {
    let month: Date
    let thisMonth: [Verdict: Int]
    let lastMonth: [Verdict: Int]

    init(entries: [CartEntry], now: Date, calendar: Calendar) {
        let start = calendar.dateInterval(of: .month, for: now)!.start
        let previous = calendar.date(byAdding: .month, value: -1, to: start)!
        month = start
        var this: [Verdict: Int] = [:], last: [Verdict: Int] = [:]
        for entry in entries {
            if entry.addedAt >= start, calendar.isDate(entry.addedAt, equalTo: start, toGranularity: .month) {
                this[entry.verdict, default: 0] += 1
            } else if calendar.isDate(entry.addedAt, equalTo: previous, toGranularity: .month) {
                last[entry.verdict, default: 0] += 1
            }
        }
        thisMonth = this
        lastMonth = last
    }

    func count(_ verdict: Verdict) -> Int { thisMonth[verdict] ?? 0 }
    func lastCount(_ verdict: Verdict) -> Int { lastMonth[verdict] ?? 0 }
    /// Change in the number of products since last month (positive = more).
    func change(_ verdict: Verdict) -> Int { count(verdict) - lastCount(verdict) }

    var total: Int { thisMonth.values.reduce(0, +) }
    var lastTotal: Int { lastMonth.values.reduce(0, +) }
    var hasLastMonth: Bool { lastTotal > 0 }

    /// Share of this month's products with this verdict, 0...1.
    func share(_ verdict: Verdict) -> Double { total == 0 ? 0 : Double(count(verdict)) / Double(total) }
    func lastShare(_ verdict: Verdict) -> Double { lastTotal == 0 ? 0 : Double(lastCount(verdict)) / Double(lastTotal) }

    /// Change in the Good share, in percentage points (e.g. 45% → 60% is +15).
    var goodShareChange: Int {
        Int((share(.good) * 100).rounded()) - Int((lastShare(.good) * 100).rounded())
    }

    /// One plain sentence for the top of History.
    var headline: String {
        guard total > 0 else {
            return hasLastMonth ? "Nothing added yet this month. Last month you added \(lastTotal)." : "Add products to your cart to see your month."
        }
        let good = Int((share(.good) * 100).rounded())
        guard hasLastMonth else { return "\(good)% of your cart is Good this month." }
        let delta = goodShareChange
        if delta > 0 { return "\(good)% Good this month, up \(delta) points on last month." }
        if delta < 0 { return "\(good)% Good this month, down \(-delta) points on last month." }
        return "\(good)% Good this month, the same as last month."
    }
}

#if DEBUG
extension CartStore {
    /// Sample cart for screenshots and previews (launch with `-screenshotSeedCart YES`).
    func seedDemo(now: Date = .now, calendar: Calendar = .current) {
        guard entries.isEmpty else { return }
        let samples: [(String, String, String?, Int)] = [
            ("0030000010204", "Old Fashioned Rolled Oats", "Quaker Oats", 89),
            ("3017620422003", "Nutella", "Ferrero", 32),
            ("5449000000996", "Coca-Cola Original", "Coca-Cola", 18),
            ("0016000275287", "Cheerios", "General Mills", 63),
            ("0038000222634", "Frosted Strawberry Pop-Tarts", "Kellogg's", 21),
            ("8076809513753", "Spaghetti n.5", "Barilla", 81),
            ("3175680011480", "Plain Greek Yogurt", "Fage", 84),
            ("7622210449283", "Prince Chocolate Biscuits", "LU", 38),
        ]
        // This month: 7 Good, 3 Bad, 2 Ugly. Last month: 4 Good, 3 Bad, 5 Ugly.
        let thisMonth = [0, 5, 6, 0, 5, 6, 0, 3, 3, 3, 1, 4]
        let lastMonth = [0, 5, 6, 0, 3, 3, 3, 1, 2, 4, 7, 1]
        let start = calendar.dateInterval(of: .month, for: now)!.start
        let daysSoFar = max(1, calendar.dateComponents([.day], from: start, to: now).day ?? 1)
        func entry(_ index: Int, _ date: Date) -> CartEntry {
            let s = samples[index]
            return CartEntry(barcode: s.0, name: s.1, brand: s.2, score: s.3, verdict: Verdict(score: s.3), addedAt: date)
        }
        for (i, index) in thisMonth.enumerated() {
            add(entry(index, calendar.date(byAdding: .hour, value: -(i * daysSoFar * 24 / thisMonth.count) - 1, to: now)!))
        }
        for (i, index) in lastMonth.enumerated() {
            add(entry(index, calendar.date(byAdding: .day, value: -(2 + i * 2), to: start)!))
        }
    }
}
#endif
