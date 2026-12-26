import Foundation

/// Looks products up in Open Food Facts (https://world.openfoodfacts.org).
/// Data is available under the Open Database License, so the app must credit it.
/// For production, import the nightly data export into our own server instead of calling this per scan.
struct OpenFoodFactsClient: Sendable {
    enum LookupError: LocalizedError, Equatable {
        case invalidBarcode
        case notFound
        case network(String)
        case badResponse

        var errorDescription: String? {
            switch self {
            case .invalidBarcode: "That doesn't look like a product barcode."
            case .notFound: "We don't have this product yet."
            case .network(let message): message
            case .badResponse: "The product database sent something we couldn't read. Try again."
            }
        }
    }

    static let shared = OpenFoodFactsClient()

    var baseURL = URL(string: "https://world.openfoodfacts.org")!
    var session: URLSession = .shared

    static let fields = [
        "code", "product_name", "product_name_en", "generic_name", "brands", "quantity",
        "image_front_url", "image_front_small_url",
        "ingredients_text", "ingredients_text_en", "ingredients_n",
        "additives_tags", "labels_tags", "categories_tags",
        "nova_group", "nutriscore_grade", "nutriments",
    ]

    func product(barcode raw: String) async throws -> Product {
        let barcode = Barcode.normalize(raw)
        guard Barcode.isValid(barcode) else { throw LookupError.invalidBarcode }

        var components = URLComponents(url: baseURL.appending(path: "api/v2/product/\(barcode).json"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "fields", value: Self.fields.joined(separator: ","))]

        var request = URLRequest(url: components.url!, timeoutInterval: 15)
        // Open Food Facts asks apps to identify themselves.
        request.setValue("ZeroJunk-iOS/1.0 (hello@zerojunk.co)", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .notConnectedToInternet {
            throw LookupError.network("You're offline. Connect to the internet and try again.")
        } catch {
            throw LookupError.network("Couldn't reach the product database. Try again.")
        }

        if let http = response as? HTTPURLResponse, http.statusCode == 404 { throw LookupError.notFound }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw LookupError.badResponse
        }
        guard let product = try Self.parse(data, barcode: barcode) else { throw LookupError.notFound }
        return product
    }

    /// Parses an Open Food Facts product response. Returns nil when the product isn't in the database.
    static func parse(_ data: Data, barcode: String) throws -> Product? {
        // Some product texts contain raw control characters, which strict JSON parsers reject.
        let cleaned = Data(data.map { $0 < 0x20 ? 0x20 : $0 })
        guard let root = try JSONSerialization.jsonObject(with: cleaned) as? [String: Any] else {
            throw LookupError.badResponse
        }
        guard (root["status"] as? Int) == 1 || (root["status"] as? String) == "1",
              let p = root["product"] as? [String: Any] else { return nil }
        return product(from: p, barcode: barcode)
    }

    /// Builds a Product from one Open Food Facts product object (from a lookup or a search).
    static func product(from p: [String: Any], barcode: String) -> Product {
        let nutriments = p["nutriments"] as? [String: Any] ?? [:]
        func nutrient(_ key: String) -> Double? { number(nutriments["\(key)_100g"]) }

        let name = [p["product_name"], p["product_name_en"], p["generic_name"]]
            .compactMap { ($0 as? String)?.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? "Unnamed product"

        let brand = (p["brands"] as? String)?
            .split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces) }

        let imageString = (p["image_front_url"] as? String) ?? (p["image_front_small_url"] as? String)

        return Product(
            barcode: (p["code"] as? String) ?? barcode,
            name: name,
            brand: brand?.isEmpty == false ? brand : nil,
            quantity: (p["quantity"] as? String).flatMap { $0.isEmpty ? nil : $0 },
            imageURL: imageString.flatMap(URL.init(string:)),
            ingredientsText: bestIngredients(english: p["ingredients_text_en"] as? String, any: p["ingredients_text"] as? String),
            ingredientCount: number(p["ingredients_n"]).map { Int($0) },
            additiveTags: p["additives_tags"] as? [String] ?? [],
            labelTags: p["labels_tags"] as? [String] ?? [],
            categoryTags: p["categories_tags"] as? [String] ?? [],
            novaGroup: number(p["nova_group"]).map { Int($0) },
            nutriScoreGrade: (p["nutriscore_grade"] as? String).flatMap { ["a", "b", "c", "d", "e"].contains($0) ? $0 : nil },
            nutrients: Nutrients(
                energyKJ: nutrient("energy-kj") ?? nutrient("energy"),
                energyKcal: nutrient("energy-kcal"),
                sugars: nutrient("sugars"),
                saturatedFat: nutrient("saturated-fat"),
                salt: nutrient("salt") ?? nutrient("sodium").map { $0 * 2.5 },
                fiber: nutrient("fiber"),
                protein: nutrient("proteins"),
                fruitVegNutsPercent: nutrient("fruits-vegetables-nuts-estimate-from-ingredients")
                    ?? number(p["fruits-vegetables-nuts_100g_estimate"])
            )
        )
    }

    /// Products in a category, most popular first, optionally sold in one country.
    /// Only Nutri-Score A and B products are asked for, since we're looking for better options.
    func search(category: String, country: String?, limit: Int = 40) async throws -> [Product] {
        var components = URLComponents(url: baseURL.appending(path: "api/v2/search"), resolvingAgainstBaseURL: false)!
        var items = [
            URLQueryItem(name: "categories_tags", value: category),
            URLQueryItem(name: "nutrition_grades_tags", value: "a|b"),
            URLQueryItem(name: "sort_by", value: "popularity_key"),
            URLQueryItem(name: "page_size", value: String(limit)),
            URLQueryItem(name: "fields", value: Self.fields.joined(separator: ",")),
        ]
        if let country { items.append(URLQueryItem(name: "countries_tags", value: country)) }
        components.queryItems = items

        var request = URLRequest(url: components.url!, timeoutInterval: 20)
        request.setValue("ZeroJunk-iOS/1.0 (hello@zerojunk.co)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw LookupError.badResponse }
        let cleaned = Data(data.map { $0 < 0x20 ? 0x20 : $0 })
        guard let root = try JSONSerialization.jsonObject(with: cleaned) as? [String: Any] else { throw LookupError.badResponse }
        let products = root["products"] as? [[String: Any]] ?? []
        return products.compactMap { p in
            guard let code = p["code"] as? String, !code.isEmpty else { return nil }
            return Self.product(from: p, barcode: code)
        }
    }

    /// Prefers the English ingredient list unless it's empty or placeholder text.
    static func bestIngredients(english: String?, any: String?) -> String? {
        func usable(_ text: String?) -> String? {
            guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), text.count >= 3 else { return nil }
            // Skip database placeholders such as "实验-Ingredients-EN".
            if text.lowercased().contains("ingredients-en") { return nil }
            return text
        }
        return usable(english) ?? usable(any)
    }

    /// Open Food Facts sends some numbers as strings.
    private static func number(_ value: Any?) -> Double? {
        switch value {
        case let n as NSNumber: n.doubleValue
        case let s as String: Double(s.replacingOccurrences(of: ",", with: "."))
        default: nil
        }
    }
}
