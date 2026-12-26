import Foundation
import Testing
@testable import NoJunk

@Suite("Open Food Facts parsing")
struct OpenFoodFactsParsingTests {
    @Test func parsesAProduct() throws {
        let json = """
        {"code":"0016000275287","status":1,"product":{
          "code":"0016000275287","product_name":"Cheerios","brands":"Cheerios, General Mills","quantity":"18 oz (510 g)",
          "image_front_url":"https://images.openfoodfacts.org/x.jpg",
          "ingredients_text":"Whole Grain Oats, Corn Starch, Sugar, Salt","ingredients_n":"4",
          "additives_tags":["en:e340","en:e340iii"],"labels_tags":["en:kosher"],"categories_tags":["en:breakfast-cereals"],
          "nutriscore_grade":"c",
          "nutriments":{"energy-kj_100g":1801.28,"energy-kcal_100g":358.97,"sugars_100g":5.13,"saturated-fat_100g":1.28,
                        "salt_100g":"1.22","fiber_100g":10.26,"proteins_100g":12.82,
                        "fruits-vegetables-nuts-estimate-from-ingredients_100g":0}
        }}
        """
        let product = try #require(try OpenFoodFactsClient.parse(Data(json.utf8), barcode: "0016000275287"))
        #expect(product.name == "Cheerios")
        #expect(product.brand == "Cheerios")
        #expect(product.ingredientCount == 4)
        #expect(product.nutrients.salt == 1.22)
        #expect(product.nutrients.energyKJ == 1801.28)
        #expect(product.novaGroup == nil)
        #expect(product.nutriScoreGrade == "c")
        #expect(product.imageURL?.absoluteString == "https://images.openfoodfacts.org/x.jpg")
    }

    @Test func notFoundReturnsNil() throws {
        let json = #"{"code":"123","status":0,"status_verbose":"product not found"}"#
        #expect(try OpenFoodFactsClient.parse(Data(json.utf8), barcode: "123") == nil)
    }

    @Test func toleratesRawControlCharacters() throws {
        let bytes = Array(#"{"status":1,"product":{"product_name":"Water"#.utf8) + [0x09, 0x01] + Array(#"","ingredients_text":"spring water"}}"#.utf8)
        let product = try #require(try OpenFoodFactsClient.parse(Data(bytes), barcode: "3274080005003"))
        #expect(product.ingredientsText == "spring water")
    }

    @Test func skipsPlaceholderEnglishIngredients() {
        #expect(OpenFoodFactsClient.bestIngredients(english: "实验-Ingredients-EN", any: "sugar, flour") == "sugar, flour")
        #expect(OpenFoodFactsClient.bestIngredients(english: "oats", any: "avoine") == "oats")
        #expect(OpenFoodFactsClient.bestIngredients(english: nil, any: "  ") == nil)
    }

    @Test func normalizesBarcodes() {
        #expect(Barcode.normalize("016000275287") == "0016000275287")
        #expect(Barcode.normalize(" 3017-6204-22003 ") == "3017620422003")
        #expect(Barcode.isValid("3017620422003"))
        #expect(!Barcode.isValid("12345"))
    }
}
