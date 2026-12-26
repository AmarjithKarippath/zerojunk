import Foundation

/// Turns text read from label photos into an ingredient list, nutrition values and additive tags.
/// Input is rows of text, top to bottom, with each row's pieces joined left to right
/// (so a nutrition table row reads like "Sugars 4.4g 1.3g").
enum LabelParser {
    // MARK: Ingredients

    /// The ingredient list: the text after "Ingredients", stopping at allergy advice, storage
    /// notes or the nutrition table. Without an "Ingredients" heading, all the text is used.
    static func ingredients(from rows: [String]) -> String {
        let text = rows.joined(separator: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        var body = Substring(text)
        if let heading = text.range(of: #"ingr[eé]dients?\s*[:.\-]?"#, options: [.regularExpression, .caseInsensitive]) {
            body = text[heading.upperBound...]
        }
        let stops = [
            "allergy advice", "allergen advice", "for allergens", "allergens:", "may contain", "may also contain",
            "nutrition", "storage", "store in", "best before", "once opened", "suitable for", "produced in",
            "manufactured", "packed in", "made in", "keep refrigerated", "serving suggestion",
        ]
        let lower = body.lowercased()
        var end = body.endIndex
        for stop in stops {
            if let r = lower.range(of: stop) {
                let offset = lower.distance(from: lower.startIndex, to: r.lowerBound)
                let candidate = body.index(body.startIndex, offsetBy: offset)
                // Ignore a stop word in the first few characters (e.g. a stray heading).
                if offset > 10, candidate < end { end = candidate }
            }
        }
        return String(body[..<end])
            .trimmingCharacters(in: CharacterSet(charactersIn: " .,;:-").union(.whitespaces))
    }

    // MARK: Nutrition

    /// Nutrition values per 100 g/ml. Takes the first number on each row, which on UK and EU labels
    /// is the per-100 g column. Rows that can't be read are left nil for the user to fill in.
    static func nutrients(from rows: [String]) -> Nutrients {
        var n = Nutrients()
        var sodium: Double?
        for raw in rows {
            let row = raw.lowercased().replacingOccurrences(of: ",", with: ".")
            if row.contains("kcal") || row.contains("kj") || row.hasPrefix("energy") {
                if n.energyKcal == nil { n.energyKcal = number(before: "kcal", in: row) }
                if n.energyKJ == nil { n.energyKJ = number(before: "kj", in: row) }
                continue
            }
            if row.contains("saturate") {
                if n.saturatedFat == nil { n.saturatedFat = grams(after: "saturate", in: row) }
            } else if row.contains("sugar") {
                if n.sugars == nil { n.sugars = grams(after: "sugar", in: row) }
            } else if row.contains("fibre") || row.contains("fiber") {
                if n.fiber == nil { n.fiber = grams(after: row.contains("fibre") ? "fibre" : "fiber", in: row) }
            } else if row.contains("protein") {
                if n.protein == nil { n.protein = grams(after: "protein", in: row) }
            } else if row.contains("salt") {
                if n.salt == nil { n.salt = grams(after: "salt", in: row) }
            } else if row.contains("sodium") {
                if sodium == nil { sodium = grams(after: "sodium", in: row) }
            }
        }
        if n.salt == nil, let sodium { n.salt = (sodium * 2.5 * 100).rounded() / 100 }
        return n
    }

    /// The first amount after `keyword`, in grams ("<0.5g" reads as 0.5; mg is converted).
    static func grams(after keyword: String, in row: String) -> Double? {
        guard let start = row.range(of: keyword)?.upperBound else { return nil }
        let rest = row[start...]
        guard let match = rest.firstMatch(of: /(\d+(?:\.\d+)?)\s*(mg|g)?/) else { return nil }
        guard let value = Double(match.1) else { return nil }
        return match.2 == "mg" ? value / 1000 : value
    }

    /// The number written just before a unit, e.g. 1530 in "1530kj/366kcal".
    static func number(before unit: String, in row: String) -> Double? {
        guard let match = row.firstMatch(of: try! Regex<(Substring, Substring)>("(\\d+(?:\\.\\d+)?)\\s*\(unit)")) else { return nil }
        return Double(match.1)
    }

    // MARK: Additives

    /// Additive tags such as `en:e330` from E-numbers ("E330", "E 150d") and from additive names
    /// the scorer knows ("aspartame", "monosodium glutamate").
    static func additiveTags(in ingredients: String) -> [String] {
        let text = ingredients.lowercased()
        var tags: [String] = []
        for match in text.matches(of: /\be\s?(\d{3,4})([a-f])?\b/) {
            let tag = "en:e\(match.1)\(match.2 ?? "")"
            if !tags.contains(tag) { tags.append(tag) }
        }
        for rule in AdditiveRules.all {
            let name = rule.name.lowercased().components(separatedBy: " (").first ?? ""
            let tag = "en:\(rule.code)"
            if name.count >= 4, text.contains(name), !tags.contains(where: { AdditiveRules.rule(forTag: $0)?.code == rule.code }) {
                tags.append(tag)
            }
        }
        return tags
    }
}
