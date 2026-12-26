import Foundation

enum Verdict: String, Sendable, Codable, CaseIterable {
    case good, bad, ugly

    init(score: Int) {
        switch score {
        case 70...: self = .good
        case 40..<70: self = .bad
        default: self = .ugly
        }
    }

    var title: String {
        switch self {
        case .good: "Good"
        case .bad: "Bad"
        case .ugly: "Ugly"
        }
    }

    var tagline: String {
        switch self {
        case .good: "Real food. Little or nothing to worry about."
        case .bad: "Fine now and then. A few things worth knowing."
        case .ugly: "Ultra-processed junk food. Worth swapping."
        }
    }
}

struct Finding: Sendable, Hashable, Identifiable {
    enum Kind: Sendable, Hashable { case concern(Risk), positive }

    var id: String { title }
    var title: String
    var detail: String
    var kind: Kind

    var risk: Risk? {
        if case .concern(let risk) = kind { return risk }
        return nil
    }
}

struct ScoreComponent: Sendable, Hashable, Identifiable {
    var id: String { name }
    var name: String
    /// Share of the final score, 0–1.
    var weight: Double
    /// 0–100, or nil when there was no data for it.
    var value: Double?
}

struct ScoreResult: Sendable, Hashable {
    var score: Int
    var verdict: Verdict
    var components: [ScoreComponent]
    var concerns: [Finding]
    var positives: [Finding]
    /// Why the score was held down, if a cap applied.
    var capReason: String?
    /// Missing data that made the score less certain.
    var dataNotes: [String]
    /// False when there's too little data to trust the score.
    var isReliable: Bool
}

/// The NoJunk score:
///   50% nutrition (Nutri-Score points) + 30% ingredients (additives, seed oils, added sugar)
///   + 10% processing (NOVA) + 10% clean bonus (organic, short ingredient list).
/// A high-risk additive caps the score at 39 (Ugly). Ultra-processed food with added sugar
/// in the first three ingredients is capped at 69 (Bad).
enum NoJunkScorer {
    static let weights = (nutrition: 0.5, ingredients: 0.3, processing: 0.1, clean: 0.1)

    static func score(_ product: Product) -> ScoreResult {
        let analysis = IngredientRules.analyze(product)
        var concerns: [Finding] = []
        var positives: [Finding] = []
        var notes: [String] = []

        // Nutrition
        let breakdown = NutritionScore.compute(product.nutrients, isBeverage: product.isBeverage)
        var nutrition = breakdown?.score
        if nutrition == nil, let fromGrade = NutritionScore.score(forGrade: product.nutriScoreGrade) {
            nutrition = fromGrade
            notes.append("Nutrition values are missing, so we used the product's Nutri-Score grade.")
        } else if nutrition == nil {
            notes.append("Nutrition values are missing.")
        }
        addNutritionFindings(product, concerns: &concerns, positives: &positives)

        // Ingredients
        var ingredients: Double?
        if analysis.hasIngredientList || !product.additiveTags.isEmpty {
            ingredients = ingredientScore(analysis, concerns: &concerns, positives: &positives)
        } else {
            notes.append("The ingredient list is missing.")
        }

        // Processing
        let nova = product.novaGroup ?? estimatedNova(analysis)
        if product.novaGroup == nil, nova != nil { notes.append("Processing level is estimated from the ingredients.") }
        let processing = nova.map(processingScore(nova:))
        if nova == 4 {
            concerns.append(Finding(title: "Ultra-processed", detail: "Made mostly from industrial ingredients and additives (NOVA group 4).", kind: .concern(.moderate)))
        } else if nova == 1 {
            positives.append(Finding(title: "Whole food", detail: "Unprocessed or minimally processed (NOVA group 1).", kind: .positive))
        }

        // Clean bonus
        let count = product.ingredientCount ?? (analysis.hasIngredientList ? analysis.topLevelIngredients.count : nil)
        var clean = 0.0
        if product.isOrganic {
            clean += 50
            positives.append(Finding(title: "Organic", detail: "Carries an official organic label.", kind: .positive))
        }
        if let count, analysis.additives.isEmpty {
            if count <= 5 {
                clean += 50
                positives.append(Finding(title: "Short ingredient list", detail: count == 1 ? "Just 1 ingredient." : "Just \(count) ingredients.", kind: .positive))
            } else if count <= 10 {
                clean += 25
            }
        }

        // Combine, re-weighting around anything missing.
        let components = [
            ScoreComponent(name: "Nutrition", weight: weights.nutrition, value: nutrition),
            ScoreComponent(name: "Ingredients", weight: weights.ingredients, value: ingredients),
            ScoreComponent(name: "Processing", weight: weights.processing, value: processing),
            ScoreComponent(name: "Clean bonus", weight: weights.clean, value: clean),
        ]
        let known = components.filter { $0.value != nil }
        let knownWeight = known.reduce(0) { $0 + $1.weight }
        var score = known.reduce(0) { $0 + $1.weight * ($1.value ?? 0) } / max(knownWeight, 0.0001)

        // Caps
        var capReason: String?
        let worstAdditive = analysis.additives.first { $0.risk == .high }
        if let worstAdditive, score > 39 {
            score = 39
            capReason = "Contains \(worstAdditive.name), a high-risk additive."
        } else if analysis.hasHydrogenatedOil, score > 39 {
            score = 39
            capReason = "Contains hydrogenated oil, a source of trans fat."
        } else if product.novaGroup == 4, analysis.sugarInFirstThree, score > 69 {
            score = 69
            capReason = "Ultra-processed, with added sugar as a main ingredient."
        }

        let rounded = Int(score.rounded())
        let reliable = nutrition != nil && ingredients != nil
        if !reliable { notes.append("There isn't enough data to score this product reliably.") }

        return ScoreResult(
            score: rounded,
            verdict: Verdict(score: rounded),
            components: components,
            concerns: concerns.sorted { ($0.risk ?? .none) > ($1.risk ?? .none) },
            positives: positives,
            capReason: capReason,
            dataNotes: notes,
            isReliable: reliable
        )
    }

    // MARK: - Parts

    static func ingredientScore(_ analysis: IngredientAnalysis, concerns: inout [Finding], positives: inout [Finding]) -> Double {
        var score = 100.0

        for additive in analysis.additives where additive.risk > .none {
            score -= additive.risk.penalty
            concerns.append(Finding(title: "\(additive.name) (\(additive.displayCode))", detail: additive.note, kind: .concern(additive.risk)))
        }

        if !analysis.seedOils.isEmpty {
            score -= min(25, Double(analysis.seedOils.count) * 10)
            concerns.append(Finding(
                title: analysis.seedOils.count == 1 ? "Seed oil" : "Seed oils",
                detail: "Contains \(list(analysis.seedOils)). Refined seed oils are a common marker of ultra-processed food.",
                kind: .concern(.limited)))
        }
        if analysis.hasPalmOil {
            score -= 10
            concerns.append(Finding(title: "Palm oil", detail: "High in saturated fat and common in ultra-processed snacks.", kind: .concern(.moderate)))
        }
        if analysis.hasHydrogenatedOil {
            score -= 35
            concerns.append(Finding(title: "Hydrogenated oil", detail: "A source of trans fat, which raises heart disease risk.", kind: .concern(.high)))
        }
        if analysis.sugarInFirstThree {
            score -= 15
            concerns.append(Finding(title: "Added sugar is a main ingredient", detail: "Sugar is one of the first three ingredients.", kind: .concern(.moderate)))
        }
        if analysis.sugarNames.count >= 3 {
            score -= 10
            concerns.append(Finding(title: "Sugar under \(analysis.sugarNames.count) names", detail: "Listed as \(list(analysis.sugarNames)).", kind: .concern(.moderate)))
        }
        if analysis.hasArtificialFlavour {
            score -= 5
            concerns.append(Finding(title: "Artificial flavours", detail: "Flavourings made in a lab rather than from food.", kind: .concern(.limited)))
        }

        if analysis.hasIngredientList && analysis.additives.isEmpty && analysis.unknownAdditiveTags.isEmpty {
            positives.append(Finding(title: "No additives", detail: "No colours, preservatives, emulsifiers or sweeteners.", kind: .positive))
        }
        return max(0, score)
    }

    static func addNutritionFindings(_ product: Product, concerns: inout [Finding], positives: inout [Finding]) {
        let n = product.nutrients
        let unit = product.isBeverage ? "100 ml" : "100 g"
        if let sugars = n.sugars {
            let high = product.isBeverage ? 8.0 : 22.5
            if sugars > high {
                concerns.append(Finding(title: "High in sugar", detail: "\(format(sugars)) g per \(unit).", kind: .concern(.moderate)))
            } else if sugars <= (product.isBeverage ? 0.5 : 5) {
                positives.append(Finding(title: "Low in sugar", detail: "\(format(sugars)) g per \(unit).", kind: .positive))
            }
        }
        if let fat = n.saturatedFat, fat > 5 {
            concerns.append(Finding(title: "High in saturated fat", detail: "\(format(fat)) g per \(unit).", kind: .concern(.moderate)))
        }
        if !product.isBeverage, let kcal = n.energyKcal ?? n.energyInKJ.map({ $0 / 4.184 }), kcal > 450 {
            concerns.append(Finding(title: "High in calories", detail: "\(Int(kcal.rounded())) kcal per \(unit). Easy to overeat, so watch the portion.", kind: .concern(.limited)))
        }
        if let salt = n.salt, salt > 1.5 {
            concerns.append(Finding(title: "High in salt", detail: "\(format(salt)) g per \(unit).", kind: .concern(.moderate)))
        }
        if let fiber = n.fiber, fiber >= 6 {
            positives.append(Finding(title: "High in fibre", detail: "\(format(fiber)) g per \(unit).", kind: .positive))
        }
        if !product.isBeverage, let protein = n.protein, protein >= 10 {
            positives.append(Finding(title: "High in protein", detail: "\(format(protein)) g per \(unit).", kind: .positive))
        }
    }

    static func processingScore(nova: Int) -> Double {
        switch nova {
        case 1: 100
        case 2: 80
        case 3: 55
        default: 15
        }
    }

    /// Rough NOVA guess when the data source has none.
    static func estimatedNova(_ analysis: IngredientAnalysis) -> Int? {
        guard analysis.hasIngredientList else { return nil }
        let count = analysis.additives.count + analysis.unknownAdditiveTags.count
        if count >= 3 || analysis.hasHydrogenatedOil || analysis.hasArtificialFlavour { return 4 }
        if count >= 1 || analysis.topLevelIngredients.count >= 8 || !analysis.sugarNames.isEmpty { return 3 }
        return analysis.topLevelIngredients.count <= 2 ? 1 : 3
    }

    private static func list(_ items: [String]) -> String {
        switch items.count {
        case 0: ""
        case 1: items[0]
        default: items.dropLast().joined(separator: ", ") + " and " + items.last!
        }
    }

    private static func format(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}
