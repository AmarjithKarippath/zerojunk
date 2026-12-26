import Foundation

/// How worried we are about an ingredient. The colours match the app: red, orange, yellow, green.
enum Risk: Int, Sendable, Comparable, CaseIterable {
    case none = 0, limited, moderate, high

    static func < (lhs: Risk, rhs: Risk) -> Bool { lhs.rawValue < rhs.rawValue }

    var title: String {
        switch self {
        case .none: "No known risk"
        case .limited: "Limited risk"
        case .moderate: "Moderate risk"
        case .high: "High risk"
        }
    }

    /// Points taken off the ingredients score for each additive at this level.
    var penalty: Double {
        switch self {
        case .none: 0
        case .limited: 5
        case .moderate: 15
        case .high: 35
        }
    }
}

struct AdditiveRule: Sendable, Hashable {
    let code: String        // "e129"
    let name: String        // "Allura Red AC (Red 40)"
    let risk: Risk
    let note: String

    var displayCode: String { code.uppercased() }
}

/// Starter rule set. Risk levels follow public assessments (EFSA, IARC, FDA and the EU warning-label
/// rules for the "Southampton" colours). Review with a nutrition expert before launch.
enum AdditiveRules {
    static let all: [AdditiveRule] = [
        // Colours
        .init(code: "e102", name: "Tartrazine (Yellow 5)", risk: .high, note: "Artificial dye. In the EU it must carry a warning that it may affect activity and attention in children."),
        .init(code: "e104", name: "Quinoline Yellow", risk: .high, note: "Artificial dye. Carries an EU warning about activity and attention in children."),
        .init(code: "e110", name: "Sunset Yellow (Yellow 6)", risk: .high, note: "Artificial dye. Carries an EU warning about activity and attention in children."),
        .init(code: "e122", name: "Carmoisine", risk: .high, note: "Artificial dye. Carries an EU warning about activity and attention in children."),
        .init(code: "e124", name: "Ponceau 4R", risk: .high, note: "Artificial dye. Carries an EU warning about activity and attention in children."),
        .init(code: "e127", name: "Erythrosine (Red 3)", risk: .high, note: "Artificial dye. The US FDA has revoked its approval in food."),
        .init(code: "e129", name: "Allura Red AC (Red 40)", risk: .high, note: "Artificial dye. Carries an EU warning about activity and attention in children."),
        .init(code: "e132", name: "Indigo Carmine (Blue 2)", risk: .moderate, note: "Artificial dye with no nutritional value."),
        .init(code: "e133", name: "Brilliant Blue (Blue 1)", risk: .moderate, note: "Artificial dye with no nutritional value."),
        .init(code: "e150c", name: "Ammonia caramel", risk: .moderate, note: "Colouring that can contain 4-MEI, a by-product of how it's made."),
        .init(code: "e150d", name: "Sulphite ammonia caramel", risk: .moderate, note: "Colouring that can contain 4-MEI, a by-product of how it's made."),
        .init(code: "e171", name: "Titanium dioxide", risk: .high, note: "Whitening agent banned as a food additive in the EU since 2022."),
        .init(code: "e100", name: "Curcumin", risk: .none, note: "Natural colour from turmeric."),
        .init(code: "e160a", name: "Carotenes", risk: .none, note: "Natural colour, as found in carrots."),
        .init(code: "e160c", name: "Paprika extract", risk: .none, note: "Natural colour from paprika."),
        .init(code: "e162", name: "Beetroot red", risk: .none, note: "Natural colour from beetroot."),

        // Preservatives
        .init(code: "e210", name: "Benzoic acid", risk: .moderate, note: "Preservative. Can form small amounts of benzene with vitamin C."),
        .init(code: "e211", name: "Sodium benzoate", risk: .moderate, note: "Preservative. Can form small amounts of benzene with vitamin C."),
        .init(code: "e200", name: "Sorbic acid", risk: .limited, note: "Preservative, generally well tolerated."),
        .init(code: "e202", name: "Potassium sorbate", risk: .limited, note: "Preservative, generally well tolerated."),
        .init(code: "e220", name: "Sulphur dioxide", risk: .moderate, note: "Sulphite preservative. A common trigger for people with sulphite sensitivity."),
        .init(code: "e223", name: "Sodium metabisulphite", risk: .moderate, note: "Sulphite preservative. A common trigger for people with sulphite sensitivity."),
        .init(code: "e249", name: "Potassium nitrite", risk: .high, note: "Curing salt. Nitrites in processed meat are linked to cancer risk (IARC)."),
        .init(code: "e250", name: "Sodium nitrite", risk: .high, note: "Curing salt. Nitrites in processed meat are linked to cancer risk (IARC)."),
        .init(code: "e251", name: "Sodium nitrate", risk: .high, note: "Curing salt that converts to nitrite."),
        .init(code: "e252", name: "Potassium nitrate", risk: .high, note: "Curing salt that converts to nitrite."),
        .init(code: "e282", name: "Calcium propionate", risk: .limited, note: "Preservative used in bread."),
        .init(code: "e270", name: "Lactic acid", risk: .none, note: "Natural acid, also made by fermentation."),

        // Antioxidants
        .init(code: "e319", name: "TBHQ", risk: .moderate, note: "Synthetic antioxidant used to stop oils going rancid."),
        .init(code: "e320", name: "BHA", risk: .high, note: "Synthetic antioxidant classed as possibly carcinogenic (IARC group 2B)."),
        .init(code: "e321", name: "BHT", risk: .moderate, note: "Synthetic antioxidant. Many brands have removed it."),
        .init(code: "e300", name: "Ascorbic acid (vitamin C)", risk: .none, note: "Vitamin C."),
        .init(code: "e306", name: "Tocopherols (vitamin E)", risk: .none, note: "Vitamin E."),
        .init(code: "e307", name: "Alpha-tocopherol", risk: .none, note: "Vitamin E."),
        .init(code: "e330", name: "Citric acid", risk: .none, note: "Natural acid, as found in citrus fruit."),

        // Phosphates
        .init(code: "e338", name: "Phosphoric acid", risk: .limited, note: "Acid used in colas. High phosphate intake is a concern for some people."),
        .init(code: "e339", name: "Sodium phosphates", risk: .limited, note: "Phosphate additive."),
        .init(code: "e340", name: "Potassium phosphates", risk: .limited, note: "Phosphate additive."),
        .init(code: "e341", name: "Calcium phosphates", risk: .limited, note: "Phosphate additive."),
        .init(code: "e450", name: "Diphosphates", risk: .limited, note: "Phosphate additive, often a raising agent."),
        .init(code: "e451", name: "Triphosphates", risk: .limited, note: "Phosphate additive."),
        .init(code: "e452", name: "Polyphosphates", risk: .limited, note: "Phosphate additive."),

        // Emulsifiers, thickeners and stabilisers
        .init(code: "e322", name: "Lecithins", risk: .none, note: "Emulsifier, usually from soy or sunflower."),
        .init(code: "e407", name: "Carrageenan", risk: .moderate, note: "Thickener from seaweed. Some studies link it to gut inflammation."),
        .init(code: "e433", name: "Polysorbate 80", risk: .moderate, note: "Synthetic emulsifier. Animal studies link it to gut microbiome changes."),
        .init(code: "e466", name: "Carboxymethyl cellulose", risk: .moderate, note: "Synthetic emulsifier. Studies link it to gut microbiome changes."),
        .init(code: "e471", name: "Mono- and diglycerides of fatty acids", risk: .limited, note: "Emulsifier common in ultra-processed food."),
        .init(code: "e476", name: "PGPR", risk: .limited, note: "Emulsifier used in chocolate."),
        .init(code: "e1442", name: "Hydroxypropyl distarch phosphate", risk: .limited, note: "Modified starch."),
        .init(code: "e412", name: "Guar gum", risk: .none, note: "Natural thickener from guar beans."),
        .init(code: "e414", name: "Gum arabic", risk: .none, note: "Natural gum from acacia trees."),
        .init(code: "e415", name: "Xanthan gum", risk: .none, note: "Thickener made by fermentation."),
        .init(code: "e418", name: "Gellan gum", risk: .none, note: "Thickener made by fermentation."),
        .init(code: "e422", name: "Glycerol", risk: .none, note: "Humectant that keeps food moist."),
        .init(code: "e428", name: "Gelatine", risk: .none, note: "Animal protein used for texture."),
        .init(code: "e440", name: "Pectin", risk: .none, note: "Natural fibre from fruit."),

        // Raising agents and minerals
        .init(code: "e500", name: "Sodium carbonates", risk: .none, note: "Baking soda."),
        .init(code: "e503", name: "Ammonium carbonates", risk: .none, note: "Raising agent."),
        .init(code: "e336", name: "Potassium tartrates", risk: .none, note: "Cream of tartar."),
        .init(code: "e170", name: "Calcium carbonate", risk: .none, note: "Mineral, also a calcium source."),

        // Flavour enhancers
        .init(code: "e621", name: "Monosodium glutamate (MSG)", risk: .limited, note: "Flavour enhancer. A sign of savoury ultra-processed food."),
        .init(code: "e627", name: "Disodium guanylate", risk: .limited, note: "Flavour enhancer."),
        .init(code: "e631", name: "Disodium inosinate", risk: .limited, note: "Flavour enhancer."),
        .init(code: "e635", name: "Disodium ribonucleotides", risk: .limited, note: "Flavour enhancer."),

        // Sweeteners
        .init(code: "e950", name: "Acesulfame K", risk: .moderate, note: "Artificial sweetener."),
        .init(code: "e951", name: "Aspartame", risk: .moderate, note: "Artificial sweetener classed as possibly carcinogenic (IARC group 2B, 2023)."),
        .init(code: "e952", name: "Cyclamates", risk: .moderate, note: "Artificial sweetener, not allowed in the US."),
        .init(code: "e954", name: "Saccharin", risk: .limited, note: "Artificial sweetener."),
        .init(code: "e955", name: "Sucralose", risk: .moderate, note: "Artificial sweetener."),
        .init(code: "e960", name: "Steviol glycosides", risk: .limited, note: "Sweetener from the stevia plant."),
        .init(code: "e420", name: "Sorbitol", risk: .limited, note: "Sugar alcohol. Large amounts can cause bloating."),
        .init(code: "e965", name: "Maltitol", risk: .limited, note: "Sugar alcohol. Large amounts can cause bloating."),
        .init(code: "e967", name: "Xylitol", risk: .limited, note: "Sugar alcohol. Toxic to dogs, so keep it away from pets."),
        .init(code: "e968", name: "Erythritol", risk: .limited, note: "Sugar alcohol."),

        // Flour treatment
        .init(code: "e924", name: "Potassium bromate", risk: .high, note: "Flour improver banned in the EU, UK and many other countries."),
    ]

    private static let byCode: [String: AdditiveRule] = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0) })

    /// Finds the rule for a tag such as `en:e322i` or `en:e150d`. Tries the exact code first,
    /// then without a roman-numeral suffix (e322i → e322), then without a trailing letter.
    static func rule(forTag tag: String) -> AdditiveRule? {
        var code = tag.lowercased()
        if let colon = code.lastIndex(of: ":") { code = String(code[code.index(after: colon)...]) }
        if let rule = byCode[code] { return rule }

        for suffix in ["iii", "ii", "iv", "vi", "v", "i"] where code.hasSuffix(suffix) {
            let base = String(code.dropLast(suffix.count))
            if let rule = byCode[base] { return rule }
        }
        if let last = code.last, last.isLetter, let rule = byCode[String(code.dropLast())] { return rule }
        return nil
    }

    static var sweetenerCodes: Set<String> { ["e950", "e951", "e952", "e954", "e955", "e960", "e962"] }
}

/// What the ingredient list tells us, beyond additive codes.
struct IngredientAnalysis: Sendable, Hashable {
    var additives: [AdditiveRule] = []
    var unknownAdditiveTags: [String] = []
    var seedOils: [String] = []
    var hasPalmOil = false
    var hasHydrogenatedOil = false
    var sugarNames: [String] = []
    var sugarInFirstThree = false
    var hasArtificialFlavour = false
    var topLevelIngredients: [String] = []
    var hasIngredientList: Bool { !topLevelIngredients.isEmpty }
}

enum IngredientRules {
    /// Refined seed oils, in English plus common French, Spanish and German label wording.
    static let seedOilTerms: [(match: String, name: String)] = [
        ("sunflower oil", "sunflower oil"), ("huile de tournesol", "sunflower oil"), ("aceite de girasol", "sunflower oil"), ("sonnenblumenöl", "sunflower oil"),
        ("soybean oil", "soybean oil"), ("soya oil", "soybean oil"), ("soy oil", "soybean oil"), ("huile de soja", "soybean oil"), ("aceite de soja", "soybean oil"),
        ("canola oil", "canola oil"), ("rapeseed oil", "canola oil"), ("huile de colza", "canola oil"), ("rapsöl", "canola oil"),
        ("corn oil", "corn oil"), ("maize oil", "corn oil"), ("huile de maïs", "corn oil"),
        ("cottonseed oil", "cottonseed oil"), ("safflower oil", "safflower oil"),
        ("grapeseed oil", "grapeseed oil"), ("rice bran oil", "rice bran oil"),
        ("vegetable oil", "vegetable oil"), ("huile végétale", "vegetable oil"), ("aceite vegetal", "vegetable oil"),
    ]

    static let palmOilTerms = ["palm oil", "palm kernel", "palm fat", "huile de palme", "graisse de palme", "aceite de palma", "palmöl", "palmfett"]
    static let hydrogenatedTerms = ["hydrogenated", "hydrogéné", "hidrogenad"]
    static let artificialFlavourTerms = ["artificial flavor", "artificial flavour"]

    /// Added sugars under their many names. Matched against each top-level ingredient.
    static let sugarTerms: [(match: String, name: String)] = [
        ("high fructose corn syrup", "high fructose corn syrup"), ("glucose-fructose syrup", "glucose-fructose syrup"),
        ("glucose syrup", "glucose syrup"), ("corn syrup", "corn syrup"), ("brown rice syrup", "rice syrup"), ("rice syrup", "rice syrup"),
        ("malt syrup", "malt syrup"), ("golden syrup", "golden syrup"), ("invert sugar", "invert sugar"),
        ("evaporated cane juice", "cane juice"), ("cane juice", "cane juice"),
        ("brown sugar", "brown sugar"), ("cane sugar", "cane sugar"), ("coconut sugar", "coconut sugar"), ("sugar", "sugar"),
        ("dextrose", "dextrose"), ("maltodextrin", "maltodextrin"), ("fructose", "fructose"), ("sucrose", "sucrose"),
        ("honey", "honey"), ("agave", "agave syrup"), ("molasses", "molasses"),
        ("sucre", "sugar"), ("sirop de glucose", "glucose syrup"), ("azúcar", "sugar"), ("jarabe", "syrup"), ("zucker", "sugar"),
    ]

    static func analyze(_ product: Product) -> IngredientAnalysis {
        var result = IngredientAnalysis()

        // Additives from the data source's tags, deduplicated by rule (e322 and e322i are the same).
        var seenCodes = Set<String>()
        for tag in product.additiveTags {
            if let rule = AdditiveRules.rule(forTag: tag) {
                if seenCodes.insert(rule.code).inserted { result.additives.append(rule) }
            } else {
                result.unknownAdditiveTags.append(tag)
            }
        }
        result.additives.sort { $0.risk > $1.risk }

        guard let text = product.ingredientsText?.lowercased(), !text.isEmpty else { return result }

        result.topLevelIngredients = splitTopLevel(text)

        var oils: [String] = []
        for term in seedOilTerms where text.contains(term.match) && !oils.contains(term.name) {
            oils.append(term.name)
        }
        // Lists like "vegetable oil (canola, soybean and/or sunflower oil)": look just before each "oil".
        var searchStart = text.startIndex
        while let oil = text.range(of: "oil", range: searchStart..<text.endIndex) {
            let windowStart = text.index(oil.lowerBound, offsetBy: -50, limitedBy: text.startIndex) ?? text.startIndex
            let window = text[windowStart..<oil.lowerBound]
            for (word, name) in [("canola", "canola oil"), ("rapeseed", "canola oil"), ("soybean", "soybean oil"), ("sunflower", "sunflower oil"), ("cottonseed", "cottonseed oil"), ("safflower", "safflower oil")]
            where !oils.contains(name) && mentionsAsOil(word, in: window) {
                oils.append(name)
            }
            searchStart = oil.upperBound
        }
        // "Vegetable oil" only counts on its own when no specific seed oil is named.
        if oils.count > 1 { oils.removeAll { $0 == "vegetable oil" } }
        result.seedOils = oils

        result.hasPalmOil = palmOilTerms.contains { text.contains($0) }
        result.hasHydrogenatedOil = hydrogenatedTerms.contains { text.contains($0) }
            && !text.contains("non-hydrogenated") && !text.contains("non hydrogenated")
        result.hasArtificialFlavour = artificialFlavourTerms.contains { text.contains($0) }

        var sugars: [String] = []
        for (index, ingredient) in result.topLevelIngredients.enumerated() {
            guard !ingredient.contains("no added sugar"), !ingredient.contains("sugar free") else { continue }
            if let term = sugarTerms.first(where: { ingredient.contains($0.match) }) {
                if !sugars.contains(term.name) { sugars.append(term.name) }
                if index < 3 { result.sugarInFirstThree = true }
            }
        }
        result.sugarNames = sugars
        return result
    }

    /// True when `word` appears in `window` as an oil source, not as "sunflower seeds" or "sunflower lecithin".
    private static func mentionsAsOil(_ word: String, in window: Substring) -> Bool {
        var start = window.startIndex
        while let found = window.range(of: word, range: start..<window.endIndex) {
            let rest = window[found.upperBound...].drop { $0 == " " || $0 == "-" }
            if !rest.hasPrefix("seed") && !rest.hasPrefix("lecithin") && !rest.hasPrefix("kernel") { return true }
            start = found.upperBound
        }
        return false
    }

    /// Splits "sugar, palm oil, hazelnuts (13%), cocoa (fat-reduced, 7%)" into top-level items,
    /// ignoring commas inside brackets.
    static func splitTopLevel(_ text: String) -> [String] {
        var items: [String] = []
        var current = ""
        var depth = 0
        for char in text {
            if "([{".contains(char) {
                depth += 1
            } else if ")]}".contains(char) {
                depth = max(0, depth - 1)
            } else if (char == "," || char == ";") && depth == 0 {
                items.append(current)
                current = ""
                continue
            }
            current.append(char)
        }
        items.append(current)
        return items
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".*_"))) }
            .filter { !$0.isEmpty }
    }
}
