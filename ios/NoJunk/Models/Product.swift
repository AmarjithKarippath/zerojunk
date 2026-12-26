import Foundation

/// Nutrition values per 100 g (or 100 ml for drinks). `nil` means the label data is missing.
struct Nutrients: Sendable, Hashable, Codable {
    var energyKJ: Double?
    var energyKcal: Double?
    var sugars: Double?
    var saturatedFat: Double?
    var salt: Double?
    var fiber: Double?
    var protein: Double?
    /// Estimated share of fruit, vegetables, legumes and nuts, 0–100.
    var fruitVegNutsPercent: Double?

    /// Energy in kJ, converted from kcal when only kcal is known.
    var energyInKJ: Double? { energyKJ ?? energyKcal.map { $0 * 4.184 } }
}

struct Product: Sendable, Hashable, Identifiable {
    var id: String { barcode }

    var barcode: String
    var name: String
    var brand: String?
    var quantity: String?
    var imageURL: URL?
    /// The ingredient list as printed on the label.
    var ingredientsText: String?
    /// Number of ingredients, when the data source counted them.
    var ingredientCount: Int?
    /// Additive tags such as `en:e129`.
    var additiveTags: [String] = []
    var labelTags: [String] = []
    var categoryTags: [String] = []
    /// NOVA processing group, 1 (unprocessed) to 4 (ultra-processed).
    var novaGroup: Int?
    /// Nutri-Score grade a–e, used only when nutrition values are missing.
    var nutriScoreGrade: String?
    var nutrients = Nutrients()

    var isBeverage: Bool {
        categoryTags.contains("en:beverages")
    }

    var isOrganic: Bool {
        labelTags.contains { $0 == "en:organic" || $0 == "en:eu-organic" || $0 == "en:usda-organic" || $0.hasSuffix("-organic") }
    }
}

enum Barcode {
    /// Keeps digits only. A 12-digit UPC-A gets a leading zero, which is how Open Food Facts stores it.
    static func normalize(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        return digits.count == 12 ? "0" + digits : digits
    }

    static func isValid(_ code: String) -> Bool {
        [8, 13, 14].contains(code.count) && code.allSatisfy(\.isNumber)
    }
}
