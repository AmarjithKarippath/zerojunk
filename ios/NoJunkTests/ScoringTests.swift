import Foundation
import Testing
@testable import NoJunk

private func product(
    ingredients: String?,
    additives: [String] = [],
    nova: Int? = nil,
    labels: [String] = [],
    categories: [String] = [],
    nutrients: Nutrients = Nutrients()
) -> Product {
    Product(barcode: "0000000000000", name: "Test", ingredientsText: ingredients, additiveTags: additives,
            labelTags: labels, categoryTags: categories, novaGroup: nova, nutrients: nutrients)
}

@Suite("Ingredient rules")
struct IngredientRuleTests {
    @Test func matchesAdditiveTagVariants() {
        #expect(AdditiveRules.rule(forTag: "en:e129")?.risk == .high)
        #expect(AdditiveRules.rule(forTag: "en:e322i")?.code == "e322")
        #expect(AdditiveRules.rule(forTag: "en:e340iii")?.code == "e340")
        #expect(AdditiveRules.rule(forTag: "en:e150d")?.code == "e150d")
        #expect(AdditiveRules.rule(forTag: "en:e160a")?.code == "e160a")
        #expect(AdditiveRules.rule(forTag: "en:e99999") == nil)
    }

    @Test func splitsOnlyTopLevelCommas() {
        let items = IngredientRules.splitTopLevel("sugar, palm oil, hazelnuts (13%), cocoa (fat-reduced, 7.4%), emulsifier: lecithins (soya).")
        #expect(items == ["sugar", "palm oil", "hazelnuts (13%)", "cocoa (fat-reduced, 7.4%)", "emulsifier: lecithins (soya)"])
    }

    @Test func findsSeedOilsInsideVegetableOilList() {
        let analysis = IngredientRules.analyze(product(ingredients: "Potatoes, vegetable oil (canola, corn, soybean, and/or sunflower oil), and salt"))
        #expect(analysis.seedOils.contains("canola oil"))
        #expect(analysis.seedOils.contains("soybean oil"))
        #expect(analysis.seedOils.contains("sunflower oil"))
        #expect(!analysis.seedOils.contains("vegetable oil"))
    }

    @Test func sunflowerSeedsAreNotSeedOil() {
        let analysis = IngredientRules.analyze(product(ingredients: "Oats, sunflower seeds, raisins, olive oil"))
        #expect(analysis.seedOils.isEmpty)
    }

    @Test func sunflowerLecithinIsNotSeedOil() {
        let analysis = IngredientRules.analyze(product(ingredients: "Cocoa butter, sugar, emulsifier (sunflower lecithin), coconut oil"))
        #expect(analysis.seedOils.isEmpty)
    }

    @Test func detectsSugarInFirstThreeAndItsAliases() {
        let analysis = IngredientRules.analyze(product(ingredients: "Wheat flour, sugar, palm oil, dextrose, glucose syrup, salt"))
        #expect(analysis.sugarInFirstThree)
        #expect(analysis.sugarNames == ["sugar", "dextrose", "glucose syrup"])
        #expect(analysis.hasPalmOil)
    }

    @Test func caramelColourIsNotSugar() {
        let analysis = IngredientRules.analyze(product(ingredients: "Carbonated water, caramel colour, phosphoric acid"))
        #expect(analysis.sugarNames.isEmpty)
    }

    @Test func nonHydrogenatedIsNotFlagged() {
        #expect(!IngredientRules.analyze(product(ingredients: "Non-hydrogenated palm oil, oats")).hasHydrogenatedOil)
        #expect(IngredientRules.analyze(product(ingredients: "Partially hydrogenated soybean oil, flour")).hasHydrogenatedOil)
    }
}

@Suite("Nutrition score")
struct NutritionScoreTests {
    @Test func pointsCountThresholdsExceeded() {
        #expect(NutritionScore.points(0, over: [1, 2, 3]) == 0)
        #expect(NutritionScore.points(2.5, over: [1, 2, 3]) == 2)
        #expect(NutritionScore.points(10, over: [1, 2, 3]) == 3)
    }

    @Test func oatsScoreHigh() throws {
        let oats = Nutrients(energyKJ: 1580, sugars: 1, saturatedFat: 1.2, salt: 0, fiber: 10, protein: 13)
        let result = try #require(NutritionScore.compute(oats, isBeverage: false))
        #expect(result.raw < 0)
        #expect(result.score >= 85)
    }

    @Test func nutellaScoresLow() throws {
        let nutella = Nutrients(energyKJ: 2252, sugars: 56.3, saturatedFat: 10.6, salt: 0.107, fiber: 0, protein: 6.3)
        let result = try #require(NutritionScore.compute(nutella, isBeverage: false))
        #expect(result.score < 25)
    }

    @Test func sugaryDrinkScoresNearZeroButWaterIsPerfect() throws {
        let cola = Nutrients(energyKJ: 180, sugars: 10.6, saturatedFat: 0, salt: 0)
        let water = Nutrients(energyKJ: 0, sugars: 0, saturatedFat: 0, salt: 0)
        #expect(try #require(NutritionScore.compute(cola, isBeverage: true)).score < 10)
        #expect(try #require(NutritionScore.compute(water, isBeverage: true)).score == 100)
    }

    @Test func missingValuesGiveNil() {
        #expect(NutritionScore.compute(Nutrients(energyKJ: 100), isBeverage: false) == nil)
        #expect(NutritionScore.score(forGrade: "b") == 72)
        #expect(NutritionScore.score(forGrade: "unknown") == nil)
    }
}

@Suite("ZeroJunk score")
struct NoJunkScorerTests {
    @Test func plainOatsAreGood() {
        let oats = product(ingredients: "whole grain rolled oats.", nova: 1,
                           nutrients: Nutrients(energyKJ: 1580, sugars: 1, saturatedFat: 1.2, salt: 0, fiber: 10, protein: 13))
        let result = NoJunkScorer.score(oats)
        #expect(result.verdict == .good)
        #expect(result.score >= 85)
        #expect(result.positives.contains { $0.title == "No additives" })
        #expect(result.isReliable)
    }

    @Test func nutellaIsUgly() {
        let nutella = product(
            ingredients: "sugar, palm oil, HAZELNUTS (13%), skimmed MILK powder (8.7%), low-fat cocoa (7.4%), emulsifier: lecithins (SOYA), vanillin.",
            additives: ["en:e322"], nova: 4,
            nutrients: Nutrients(energyKJ: 2252, sugars: 56.3, saturatedFat: 10.6, salt: 0.107, fiber: 0, protein: 6.3))
        let result = NoJunkScorer.score(nutella)
        #expect(result.verdict == .ugly)
        #expect(result.concerns.contains { $0.title == "Palm oil" })
        #expect(result.concerns.contains { $0.title == "Added sugar is a main ingredient" })
    }

    @Test func colaIsUgly() {
        let cola = product(ingredients: "Carbonated water, sugar, colour (E150d), acid (phosphoric acid), natural flavourings, caffeine flavouring",
                           additives: ["en:e150d", "en:e338"], nova: 4, categories: ["en:beverages"],
                           nutrients: Nutrients(energyKJ: 180, sugars: 10.6, saturatedFat: 0, salt: 0))
        #expect(NoJunkScorer.score(cola).verdict == .ugly)
    }

    @Test func highRiskAdditiveCapsTheScoreAtUgly() {
        // Great nutrition, but dyed with Red 40.
        let dyed = product(ingredients: "oats, colour (allura red)", additives: ["en:e129"], nova: 3,
                           nutrients: Nutrients(energyKJ: 1500, sugars: 1, saturatedFat: 1, salt: 0, fiber: 9, protein: 12))
        let result = NoJunkScorer.score(dyed)
        #expect(result.score == 39)
        #expect(result.verdict == .ugly)
        #expect(result.capReason?.contains("Red 40") == true)
    }

    @Test func ultraProcessedWithSugarFirstIsCappedAtBad() {
        let cereal = product(ingredients: "sugar, whole grain oats, corn starch, salt", additives: [], nova: 4,
                             nutrients: Nutrients(energyKJ: 1500, sugars: 4, saturatedFat: 0.5, salt: 0.1, fiber: 9, protein: 12))
        let result = NoJunkScorer.score(cereal)
        #expect(result.score <= 69)
        #expect(result.capReason != nil)
    }

    @Test func seedOilChipsAreBad() {
        let chips = product(ingredients: "Potatoes, vegetable oil (canola, corn, soybean, and/or sunflower oil), and salt", nova: 3,
                            nutrients: Nutrients(energyKJ: 2240, sugars: 0.5, saturatedFat: 2.5, salt: 1.2, fiber: 3.5, protein: 7))
        #expect(NoJunkScorer.score(chips).verdict == .bad)
    }

    @Test func organicShortListGetsFullCleanBonus() {
        let p = product(ingredients: "organic almonds, sea salt", nova: 1, labels: ["en:organic"],
                        nutrients: Nutrients(energyKJ: 2400, sugars: 4, saturatedFat: 3.7, salt: 0.5, fiber: 12, protein: 21))
        let clean = NoJunkScorer.score(p).components.first { $0.name == "Clean bonus" }?.value
        #expect(clean == 100)
    }

    @Test func missingDataIsFlaggedAsUnreliable() {
        let result = NoJunkScorer.score(product(ingredients: nil))
        #expect(!result.isReliable)
        #expect(!result.dataNotes.isEmpty)
    }

    @Test func missingNutritionFallsBackToGrade() {
        var p = product(ingredients: "whole grain oats", nova: 1)
        p.nutriScoreGrade = "a"
        let result = NoJunkScorer.score(p)
        #expect(result.components.first { $0.name == "Nutrition" }?.value == 90)
        #expect(result.isReliable)
    }

    @Test func verdictBands() {
        #expect(Verdict(score: 100) == .good)
        #expect(Verdict(score: 70) == .good)
        #expect(Verdict(score: 69) == .bad)
        #expect(Verdict(score: 40) == .bad)
        #expect(Verdict(score: 39) == .ugly)
        #expect(Verdict(score: 0) == .ugly)
    }
}
