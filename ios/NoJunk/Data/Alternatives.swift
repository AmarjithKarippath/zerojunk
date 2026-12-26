import Foundation

/// A better product to suggest instead of a Bad or Ugly one.
struct Alternative: Sendable, Hashable, Identifiable {
    var id: String { product.barcode }
    var product: Product
    var result: ScoreResult
}

/// Finds Good products in the same food category, preferring ones sold in the user's country.
/// Results are cached per category for the session, because Open Food Facts searches are slow
/// (several seconds) and rate-limited.
actor AlternativesFinder {
    static let shared = AlternativesFinder()

    private let client: OpenFoodFactsClient
    private var cache: [String: [Alternative]] = [:]

    init(client: OpenFoodFactsClient = .shared) {
        self.client = client
    }

    /// Nil when no search could be made (offline or the database is busy), so the screen can offer a retry.
    /// With `cachedOnly`, uses only searches already made this session (for the share card, which
    /// shouldn't wait several seconds).
    func alternatives(to product: Product, score: Int, limit: Int = 6, cachedOnly: Bool = false) async -> [Alternative]? {
        let categories = Self.searchCategories(for: product)
        guard !categories.isEmpty else { return [] }
        let country = Self.countryTag(for: Locale.current.region?.identifier)

        var found: [Alternative] = []
        var anySearchWorked = false
        // Most specific category first ("en:breakfast-cereals" before "en:cereals"), widening
        // only while there are fewer than three good matches.
        // Within a category, the user's country first, then the whole world.
        let scopes: [String?] = country == nil ? [nil] : [country, nil]
        for category in categories.prefix(2) {
            for scope in scopes {
                if found.count >= 3 { break }
                let key = "\(category)|\(scope ?? "world")"
                let candidates: [Alternative]
                if let cached = cache[key] {
                    candidates = cached
                    anySearchWorked = true
                } else if cachedOnly {
                    continue
                } else if let products = try? await client.search(category: category, country: scope) {
                    candidates = Self.goodOnes(products)
                    cache[key] = candidates
                    anySearchWorked = true
                } else {
                    continue
                }
                found = Self.merge(found, candidates, excluding: product, betterThan: score)
            }
            if found.count >= 3 { break }
        }
        return anySearchWorked ? Array(found.prefix(limit)) : nil
    }

    /// Scores search results on the phone and keeps reliable Good ones.
    static func goodOnes(_ products: [Product]) -> [Alternative] {
        products.compactMap { product in
            let result = NoJunkScorer.score(product)
            guard result.verdict == .good, result.isReliable, product.name != "Unnamed product" else { return nil }
            return Alternative(product: product, result: result)
        }
    }

    /// Adds new candidates, dropping the scanned product, worse scores and repeats of the same
    /// product under another barcode. Best score first.
    static func merge(_ current: [Alternative], _ candidates: [Alternative], excluding product: Product, betterThan score: Int) -> [Alternative] {
        func key(_ p: Product) -> String { "\(p.name.lowercased())|\((p.brand ?? "").lowercased())" }
        var seen = Set(current.map { key($0.product) })
        seen.insert(key(product))
        var merged = current
        for alt in candidates where alt.product.barcode != product.barcode && alt.result.score > score {
            if seen.insert(key(alt.product)).inserted { merged.append(alt) }
        }
        return merged.sorted { $0.result.score > $1.result.score }
    }

    /// The product's categories, most specific first, without catch-all ones.
    static func searchCategories(for product: Product) -> [String] {
        let broad: Set<String> = [
            "en:plant-based-foods-and-beverages", "en:plant-based-foods", "en:foods", "en:groceries",
            "en:beverages-and-beverages-preparations", "en:snacks", "en:sweet-snacks", "en:salty-snacks",
            "en:dairies", "en:meals", "en:beverages", "en:food-additives", "en:dietary-supplements",
        ]
        return product.categoryTags.reversed().filter { $0.hasPrefix("en:") && !broad.contains($0) }
    }

    /// Open Food Facts country tag for an ISO region code, for the countries it covers best.
    static func countryTag(for region: String?) -> String? {
        let map = [
            "GB": "united-kingdom", "IE": "ireland", "US": "united-states", "CA": "canada", "AU": "australia",
            "NZ": "new-zealand", "IN": "india", "FR": "france", "DE": "germany", "ES": "spain", "IT": "italy",
            "NL": "netherlands", "BE": "belgium", "CH": "switzerland", "AT": "austria", "PT": "portugal",
            "SE": "sweden", "DK": "denmark", "NO": "norway", "FI": "finland", "PL": "poland", "AE": "united-arab-emirates",
        ]
        return region.flatMap { map[$0.uppercased()] }.map { "en:\($0)" }
    }
}
