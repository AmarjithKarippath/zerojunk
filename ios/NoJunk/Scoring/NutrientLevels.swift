import Foundation

/// Front-of-pack levels for each nutrient, per 100 g (or 100 ml for drinks).
///
/// Sources:
/// - Sugars, saturated fat, salt: UK Department of Health / FSA front-of-pack
///   traffic-light guidance (2016). Drinks use the per-100 ml thresholds.
/// - Energy has no official colour band, so it follows the same pattern as the others:
///   low = EU "low energy" claim (≤ 40 kcal / 100 g, ≤ 20 kcal / 100 ml),
///   high = over 25% of the daily Reference Intake per 100 g (12.5% per 100 ml for drinks).
/// - Fibre and protein: EU nutrition claims (Regulation 1924/2006), "source of" and "high".
/// - Bar length is the % of the adult daily Reference Intake (EU 1169/2011; fibre 30 g, UK SACN).
enum NutrientLevels {
    enum Level: Equatable {
        case low, medium, high        // for nutrients to limit
        case none, source, rich       // for fibre and protein

        var title: String {
            switch self {
            case .low: "Low"
            case .medium: "Medium"
            case .high: "High"
            case .none: "Low"
            case .source: "Source"
            case .rich: "High"
            }
        }

        /// How the colour should read: good, caution, bad or neutral.
        var tone: Tone {
            switch self {
            case .low, .rich, .source: .good
            case .medium: .caution
            case .high: .bad
            case .none: .neutral
            }
        }
    }

    enum Tone { case good, caution, bad, neutral }

    enum Nutrient: CaseIterable {
        case energy, sugars, saturatedFat, salt, fiber, protein

        var name: String {
            switch self {
            case .energy: "Energy"
            case .sugars: "Sugars"
            case .saturatedFat: "Saturated fat"
            case .salt: "Salt"
            case .fiber: "Fibre"
            case .protein: "Protein"
            }
        }

        var unit: String { self == .energy ? "kcal" : "g" }

        /// Adult daily Reference Intake.
        var referenceIntake: Double {
            switch self {
            case .energy: 2000
            case .sugars: 90
            case .saturatedFat: 20
            case .salt: 6
            case .fiber: 30
            case .protein: 50
            }
        }
    }

    struct Reading: Equatable {
        let nutrient: Nutrient
        let value: Double
        let level: Level?
        /// Share of the daily Reference Intake in 100 g / 100 ml, 0...1+.
        var shareOfReferenceIntake: Double { value / nutrient.referenceIntake }
    }

    static func readings(for n: Nutrients, isBeverage: Bool) -> [Reading] {
        let kcal = n.energyKcal ?? n.energyInKJ.map { $0 / 4.184 }
        let values: [(Nutrient, Double?)] = [
            (.energy, kcal), (.sugars, n.sugars), (.saturatedFat, n.saturatedFat),
            (.salt, n.salt), (.fiber, n.fiber), (.protein, n.protein),
        ]
        return values.compactMap { nutrient, value in
            guard let value else { return nil }
            return Reading(nutrient: nutrient, value: value,
                           level: level(nutrient, value, isBeverage: isBeverage, kcal: kcal))
        }
    }

    static func level(_ nutrient: Nutrient, _ value: Double, isBeverage: Bool, kcal: Double?) -> Level? {
        func band(low: Double, high: Double) -> Level {
            value <= low ? .low : (value > high ? .high : .medium)
        }
        switch nutrient {
        case .energy:       return isBeverage ? band(low: 20, high: 250) : band(low: 40, high: 500)
        case .sugars:       return isBeverage ? band(low: 2.5, high: 11.25) : band(low: 5, high: 22.5)
        case .saturatedFat: return isBeverage ? band(low: 0.75, high: 2.5) : band(low: 1.5, high: 5)
        case .salt:         return isBeverage ? band(low: 0.3, high: 0.75) : band(low: 0.3, high: 1.5)
        case .fiber:
            return value >= 6 ? .rich : (value >= 3 ? .source : Level.none)
        case .protein:
            // EU claims are based on the share of energy that comes from protein.
            guard let kcal, kcal > 0 else { return nil }
            let share = value * 4 / kcal
            return share >= 0.20 ? .rich : (share >= 0.12 ? .source : Level.none)
        }
    }
}
