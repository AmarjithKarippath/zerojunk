import Testing
@testable import NoJunk

@Suite("Nutrient levels")
struct NutrientLevelsTests {
    typealias L = NutrientLevels

    @Test func foodTrafficLightBoundaries() {
        #expect(L.level(.sugars, 5, isBeverage: false, kcal: nil) == .low)
        #expect(L.level(.sugars, 5.1, isBeverage: false, kcal: nil) == .medium)
        #expect(L.level(.sugars, 22.5, isBeverage: false, kcal: nil) == .medium)
        #expect(L.level(.sugars, 22.6, isBeverage: false, kcal: nil) == .high)
        #expect(L.level(.saturatedFat, 1.5, isBeverage: false, kcal: nil) == .low)
        #expect(L.level(.saturatedFat, 5.1, isBeverage: false, kcal: nil) == .high)
        #expect(L.level(.salt, 0.3, isBeverage: false, kcal: nil) == .low)
        #expect(L.level(.salt, 1.6, isBeverage: false, kcal: nil) == .high)
    }

    @Test func drinksUseStricterThresholds() {
        #expect(L.level(.sugars, 10.6, isBeverage: true, kcal: nil) == .medium)
        #expect(L.level(.sugars, 11.3, isBeverage: true, kcal: nil) == .high)
        #expect(L.level(.sugars, 10.6, isBeverage: false, kcal: nil) == .medium)
        #expect(L.level(.energy, 18, isBeverage: true, kcal: nil) == .low)
    }

    @Test func fibreAndProteinUseClaimLevels() {
        #expect(L.level(.fiber, 2.9, isBeverage: false, kcal: nil) == L.Level.none)
        #expect(L.level(.fiber, 3, isBeverage: false, kcal: nil) == .source)
        #expect(L.level(.fiber, 6, isBeverage: false, kcal: nil) == .rich)
        // Oats: 13 g protein in 378 kcal = 13.8% of energy, a source of protein.
        #expect(L.level(.protein, 13, isBeverage: false, kcal: 378) == .source)
        // Skyr: 11 g in 57 kcal = 77% of energy, high in protein.
        #expect(L.level(.protein, 11, isBeverage: false, kcal: 57) == .rich)
        #expect(L.level(.protein, 6, isBeverage: false, kcal: nil) == nil)
    }

    @Test func nutellaReadings() {
        let n = Nutrients(energyKJ: 2252, sugars: 56.3, saturatedFat: 10.6, salt: 0.107, fiber: 0, protein: 6.3)
        let r = L.readings(for: n, isBeverage: false)
        #expect(r.map(\.nutrient) == [.energy, .sugars, .saturatedFat, .salt, .fiber, .protein])
        #expect(r[0].level == .high)            // 538 kcal
        #expect(r[1].level == .high)
        #expect(abs(r[1].shareOfReferenceIntake - 0.6256) < 0.001)
        #expect(r[3].level == .low)
        #expect(r[5].level == L.Level.none)     // 6.3 g × 4 / 538 kcal ≈ 4.7%
    }

    @Test func missingValuesAreLeftOut() {
        let r = L.readings(for: Nutrients(sugars: 3), isBeverage: false)
        #expect(r.count == 1)
    }
}
