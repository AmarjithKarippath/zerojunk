import Foundation

/// Nutrition quality from 0 (poor) to 100 (excellent), based on the points method behind Nutri-Score
/// (UK FSA / Santé publique France). Prototype: uses the original 2017 thresholds.
enum NutritionScore {
    struct Breakdown: Sendable, Hashable {
        /// Points for energy, sugars, saturated fat and sodium. Higher is worse.
        var negative: Int
        /// Points for fibre, protein and fruit, vegetables and nuts. Higher is better.
        var positive: Int
        var raw: Int { negative - positive }
        /// Converted to 0–100, where 100 is best.
        var score: Double
    }

    static func compute(_ nutrients: Nutrients, isBeverage: Bool) -> Breakdown? {
        guard let kj = nutrients.energyInKJ,
              let sugars = nutrients.sugars,
              let saturatedFat = nutrients.saturatedFat,
              let salt = nutrients.salt else { return nil }

        let sodiumMg = salt * 400
        let fruitVeg = nutrients.fruitVegNutsPercent ?? 0

        let energyPoints: Int
        let sugarPoints: Int
        let fruitVegPoints: Int
        if isBeverage {
            energyPoints = points(kj, over: [0, 30, 60, 90, 120, 150, 180, 210, 240, 270])
            sugarPoints = points(sugars, over: [0, 1.5, 3, 4.5, 6, 7.5, 9, 10.5, 12, 13.5])
            fruitVegPoints = fruitVeg > 80 ? 10 : fruitVeg > 60 ? 4 : fruitVeg > 40 ? 2 : 0
        } else {
            energyPoints = points(kj, over: [335, 670, 1005, 1340, 1675, 2010, 2345, 2680, 3015, 3350])
            sugarPoints = points(sugars, over: [4.5, 9, 13.5, 18, 22.5, 27, 31, 36, 40, 45])
            fruitVegPoints = fruitVeg > 80 ? 5 : fruitVeg > 60 ? 2 : fruitVeg > 40 ? 1 : 0
        }
        let saturatedFatPoints = points(saturatedFat, over: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
        let sodiumPoints = points(sodiumMg, over: [90, 180, 270, 360, 450, 540, 630, 720, 810, 900])
        let fiberPoints = points(nutrients.fiber ?? 0, over: [0.9, 1.9, 2.8, 3.7, 4.7])
        var proteinPoints = points(nutrients.protein ?? 0, over: [1.6, 3.2, 4.8, 6.4, 8.0])

        let negative = energyPoints + sugarPoints + saturatedFatPoints + sodiumPoints
        // Protein doesn't count for foods that are already high in "bad" points, unless they're mostly fruit and veg.
        let fruitVegMax = isBeverage ? 10 : 5
        if negative >= 11 && fruitVegPoints < fruitVegMax { proteinPoints = 0 }
        let positive = fiberPoints + proteinPoints + fruitVegPoints

        let raw = negative - positive
        let score = isBeverage ? beverageScore(raw: raw) : foodScore(raw: raw)
        return Breakdown(negative: negative, positive: positive, score: score)
    }

    /// Used when nutrition values are missing but the data source has a Nutri-Score grade.
    static func score(forGrade grade: String?) -> Double? {
        switch grade?.lowercased() {
        case "a": 90
        case "b": 72
        case "c": 55
        case "d": 35
        case "e": 15
        default: nil
        }
    }

    /// One point for each threshold the value is above.
    static func points(_ value: Double, over thresholds: [Double]) -> Int {
        thresholds.reduce(0) { value > $1 ? $0 + 1 : $0 }
    }

    /// Food points run from about −15 (best) to 40 (worst). The anchors line up with the
    /// Nutri-Score grade boundaries: A ≤ −1, B ≤ 2, C ≤ 10, D ≤ 18, E above.
    private static func foodScore(raw: Int) -> Double {
        let anchors: [(points: Double, score: Double)] = [(-15, 100), (-1, 85), (2, 70), (10, 50), (18, 25), (40, 0)]
        let x = min(max(Double(raw), anchors.first!.points), anchors.last!.points)
        for (low, high) in zip(anchors, anchors.dropFirst()) where x <= high.points {
            let t = (x - low.points) / (high.points - low.points)
            return low.score + t * (high.score - low.score)
        }
        return 0
    }

    /// Drinks are judged harder: only water-like drinks score near 100.
    private static func beverageScore(raw: Int) -> Double {
        raw <= 0 ? 100 : max(0, 100 - Double(raw) * 7)
    }
}
