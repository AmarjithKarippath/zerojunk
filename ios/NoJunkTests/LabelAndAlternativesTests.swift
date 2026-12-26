import Foundation
import Testing
@testable import NoJunk

@Suite("Reading labels")
struct LabelParserTests {
    @Test func readsAUKNutritionTable() {
        let rows = [
            "Nutrition", "Typical values Per 100g Per biscuit",
            "Energy 2034kJ 486kcal 341kJ 81kcal",
            "Fat 21.4g 3.6g", "of which saturates 10.1g 1.7g",
            "Carbohydrate 64.0g 10.7g", "of which sugars 29.1g 4.9g",
            "Fibre 3.4g 0.6g", "Protein 6.5g 1.1g", "Salt 0,82g 0.14g",
        ]
        let n = LabelParser.nutrients(from: rows)
        #expect(n.energyKcal == 486 && n.energyKJ == 2034)
        #expect(n.saturatedFat == 10.1 && n.sugars == 29.1)
        #expect(n.fiber == 3.4 && n.protein == 6.5 && n.salt == 0.82)
    }

    @Test func convertsSodiumAndMilligramsAndLessThan() {
        let n = LabelParser.nutrients(from: ["Sodium 400mg", "Sugars <0.5g", "Protein 0g"])
        #expect(n.salt == 1.0)
        #expect(n.sugars == 0.5)
        #expect(n.protein == 0)
    }

    @Test func cutsTheIngredientListAtAllergyAdvice() {
        let rows = ["Chocolate Digestives", "INGREDIENTS: Wheat Flour, Milk Chocolate (30%), Palm Oil,",
                    "Sugar, Raising Agents (E500). Allergy Advice: for allergens see bold.", "Best before: see top"]
        let text = LabelParser.ingredients(from: rows)
        #expect(text == "Wheat Flour, Milk Chocolate (30%), Palm Oil, Sugar, Raising Agents (E500)")
    }

    @Test func usesAllTheTextWithoutAHeading() {
        #expect(LabelParser.ingredients(from: ["Oats (100%)"]) == "Oats (100%)")
    }

    @Test func findsAdditivesByNumberAndName() {
        let tags = LabelParser.additiveTags(in: "Water, Sweeteners (Aspartame, E950), Colour (E 150d), Citric acid")
        #expect(tags.contains("en:e950") && tags.contains("en:e150d") && tags.contains("en:e951"))
        #expect(tags.filter { $0 == "en:e950" }.count == 1)
    }

    @Test func userAddedProductScoresFromItsLabel() {
        let junk = UserProduct(barcode: "5099999999994", name: "Choc Bar", brand: nil, quantity: nil,
                               ingredientsText: "Sugar, palm oil, glucose syrup, cocoa, emulsifier (E471), colour (E129)",
                               nutrients: Nutrients(energyKcal: 520, sugars: 55, saturatedFat: 15, salt: 0.3, fiber: 1, protein: 4),
                               isDrink: false, addedAt: .now)
        let result = NoJunkScorer.score(junk.product(imageURL: nil))
        #expect(result.verdict == .ugly)
    }
}

@Suite("Better alternatives")
struct AlternativesTests {
    func alt(_ barcode: String, _ name: String, score: Int) -> Alternative {
        Alternative(product: Product(barcode: barcode, name: name),
                    result: ScoreResult(score: score, verdict: Verdict(score: score), components: [], concerns: [], positives: [],
                                        capReason: nil, dataNotes: [], isReliable: true))
    }

    @Test func searchesTheMostSpecificCategoriesFirst() {
        let product = Product(barcode: "1", name: "Crisps",
                              categoryTags: ["en:plant-based-foods-and-beverages", "en:snacks", "en:salty-snacks", "en:crisps", "en:potato-crisps", "fr:chips-nature"])
        #expect(AlternativesFinder.searchCategories(for: product) == ["en:potato-crisps", "en:crisps"])
    }

    @Test func keepsOnlyBetterDifferentProductsBestFirst() {
        let scanned = Product(barcode: "1", name: "Choco Hoops")
        let merged = AlternativesFinder.merge([], [
            alt("1", "Choco Hoops", score: 90),     // the scanned product itself
            alt("2", "Oat Hoops", score: 75),
            alt("3", "Oat Hoops", score: 80),       // same product, other barcode
            alt("4", "Bran Flakes", score: 85),
            alt("5", "Meh Flakes", score: 40),      // not better
        ], excluding: scanned, betterThan: 45)
        #expect(merged.map(\.product.barcode) == ["4", "2"])
    }

    @Test func mapsRegionsToOpenFoodFactsCountries() {
        #expect(AlternativesFinder.countryTag(for: "GB") == "en:united-kingdom")
        #expect(AlternativesFinder.countryTag(for: "ZZ") == nil)
        #expect(AlternativesFinder.countryTag(for: nil) == nil)
    }
}
