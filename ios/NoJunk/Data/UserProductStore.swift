import Foundation
import Observation

/// A product the user added from label photos because Open Food Facts didn't have it.
struct UserProduct: Codable, Hashable, Sendable {
    var barcode: String
    var name: String
    var brand: String?
    var quantity: String?
    var ingredientsText: String?
    var nutrients: Nutrients
    var isDrink: Bool
    var addedAt: Date

    /// The product the scorer sees. Categories are unknown, so drinks are marked as beverages
    /// (which uses the drink nutrition thresholds) and nothing else.
    func product(imageURL: URL?) -> Product {
        let ingredients = ingredientsText?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasIngredients = !(ingredients ?? "").isEmpty
        return Product(
            barcode: barcode,
            name: name.isEmpty ? "Your product" : name,
            brand: brand?.isEmpty == false ? brand : nil,
            quantity: quantity?.isEmpty == false ? quantity : nil,
            imageURL: imageURL,
            ingredientsText: hasIngredients ? ingredients : nil,
            additiveTags: hasIngredients ? LabelParser.additiveTags(in: ingredients!) : [],
            categoryTags: isDrink ? ["en:beverages"] : [],
            nutrients: nutrients
        )
    }
}

/// User-added products, kept on this iPhone so the barcode scores straight away next time.
/// Open Food Facts data wins once the product appears there.
@MainActor
@Observable
final class UserProductStore {
    private(set) var products: [String: UserProduct] = [:]
    private let folder: URL

    init(folder: URL? = nil) {
        let base = folder ?? URL.applicationSupportDirectory.appending(path: "UserProducts", directoryHint: .isDirectory)
        self.folder = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: indexURL),
           let saved = try? JSONDecoder().decode([String: UserProduct].self, from: data) {
            products = saved
        }
    }

    func product(for barcode: String) -> Product? {
        guard let saved = products[barcode] else { return nil }
        return saved.product(imageURL: imageURL(for: barcode))
    }

    func save(_ product: UserProduct, frontPhoto: Data?) {
        products[product.barcode] = product
        if let frontPhoto { try? frontPhoto.write(to: photoURL(for: product.barcode), options: .atomic) }
        persist()
    }

    func remove(barcode: String) {
        products[barcode] = nil
        try? FileManager.default.removeItem(at: photoURL(for: barcode))
        persist()
    }

    private func imageURL(for barcode: String) -> URL? {
        let url = photoURL(for: barcode)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private var indexURL: URL { folder.appending(path: "products.json") }
    private func photoURL(for barcode: String) -> URL { folder.appending(path: "\(barcode).jpg") }

    private func persist() {
        if let data = try? JSONEncoder().encode(products) { try? data.write(to: indexURL, options: .atomic) }
    }
}
