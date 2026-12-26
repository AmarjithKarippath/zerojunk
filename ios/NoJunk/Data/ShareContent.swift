import Foundation

/// The four kinds of share card. The raw value goes into the share link (`?ref=share-warn`)
/// and, for people who share stats, into the share event.
enum ShareKind: String, Codable, Sendable, CaseIterable {
    /// A Bad or Ugly result: "Know someone who buys this? Warn them."
    case warn
    /// A Good result: "Found a good one? Pass it on."
    case recommend
    /// A Good buy that replaced a product the user put back.
    case swap
    /// The month so far, from History.
    case month

    /// The question shown above the share action, written to make sharing feel worth it.
    var reason: String {
        switch self {
        case .warn: "Know someone who buys this?"
        case .recommend: "Found a good one?"
        case .swap: "Nice swap!"
        case .month: "Proud of your month?"
        }
    }

    /// The action, which completes the reason: "Know someone who buys this?" "Warn a friend".
    var buttonTitle: String {
        switch self {
        case .warn: "Warn a friend"
        case .recommend: "Pass it on to a friend"
        case .swap: "Inspire a friend"
        case .month: "Share my month"
        }
    }
}

/// The month so far, for the month card: what was bought (from History) and what was
/// put back or swapped (counted on the phone).
struct MonthStats: Sendable, Equatable {
    var month: Date
    var good: Int
    var bad: Int
    var ugly: Int
    var putBacks: Int
    var swaps: Int

    var bought: Int { good + bad + ugly }
    var goodPercent: Int { bought == 0 ? 0 : Int((Double(good) / Double(bought) * 100).rounded()) }
    var hasAnything: Bool { bought > 0 || putBacks > 0 }
}

/// The text that goes with a share card (the image carries the same story).
struct ShareContent: Sendable, Equatable {
    var kind: ShareKind
    var message: String
}

enum ShareText {
    /// Leads to the website's waiting list until the app is live; `ref` says which card it came from.
    static func link(_ kind: ShareKind) -> URL {
        URL(string: "https://www.zerojunk.co/?ref=share-\(kind.rawValue)#waitlist")!
    }

    static let footer = "Scan your food free at zerojunk.co"

    /// The main reasons behind a score: the worst concerns for junk, the best points for Good food.
    static func highlights(_ result: ScoreResult, limit: Int = 3) -> [Finding] {
        if result.verdict == .good {
            return Array(result.positives.prefix(limit))
        }
        let ranked = result.concerns.enumerated().sorted { a, b in
            let ra = a.element.risk ?? .none, rb = b.element.risk ?? .none
            return ra != rb ? ra > rb : a.offset < b.offset
        }
        return ranked.prefix(limit).map(\.element)
    }

    static func product(_ product: Product, _ result: ScoreResult, alternative: Alternative? = nil) -> ShareContent {
        let kind: ShareKind = result.verdict == .good ? .recommend : .warn
        let reasons = highlights(result).map(\.title).joined(separator: ", ")
        var lines: [String] = []
        switch kind {
        case .recommend:
            lines.append("Found a good one: \(product.name)\(by(product.brand, name: product.name)) scores \(result.score)/100 on ZeroJunk (Good).")
            if !reasons.isEmpty { lines.append("Why: \(reasons).") }
        default:
            lines.append("Heads up: \(product.name)\(by(product.brand, name: product.name)) scores \(result.score)/100 on ZeroJunk (\(result.verdict.title)).")
            if !reasons.isEmpty { lines.append("Watch out for: \(reasons).") }
            if let alternative {
                lines.append("Better pick: \(alternative.product.name)\(by(alternative.product.brand, name: alternative.product.name)) (\(alternative.result.score)/100).")
            }
        }
        lines.append("Check your own food: \(link(kind).absoluteString)")
        return ShareContent(kind: kind, message: lines.joined(separator: "\n"))
    }

    static func swap(from old: ImpactTracker.PutBack, to product: Product, _ result: ScoreResult) -> ShareContent {
        let oldScore = old.score.map { " (\($0)/100)" } ?? ""
        let lines = [
            "I swapped \(old.name)\(oldScore) for \(product.name) (\(result.score)/100) today with ZeroJunk. Small swaps add up.",
            "Check your own food: \(link(.swap).absoluteString)",
        ]
        return ShareContent(kind: .swap, message: lines.joined(separator: "\n"))
    }

    static func month(_ stats: MonthStats) -> ShareContent {
        var parts: [String] = []
        if stats.putBacks > 0 {
            parts.append("\(stats.putBacks) junk \(stats.putBacks == 1 ? "product" : "products") left on the shelf")
        }
        if stats.swaps > 0 {
            parts.append("\(stats.swaps) healthier \(stats.swaps == 1 ? "swap" : "swaps")")
        }
        if stats.bought > 0 {
            parts.append("\(stats.goodPercent)% of my shop rated Good")
        }
        let monthName = stats.month.formatted(.dateTime.month(.wide))
        let summary = parts.isEmpty ? "just getting started" : listed(parts)
        let lines = [
            "My \(monthName) with ZeroJunk: \(summary).",
            "Check your own food: \(link(.month).absoluteString)",
        ]
        return ShareContent(kind: .month, message: lines.joined(separator: "\n"))
    }

    /// " by Brand", unless the name already says it ("Cheerios" by Cheerios).
    static func by(_ brand: String?, name: String) -> String {
        guard let brand = brand?.trimmingCharacters(in: .whitespaces), !brand.isEmpty,
              !name.localizedCaseInsensitiveContains(brand) else { return "" }
        return " by \(brand)"
    }

    /// "a, b and c"
    static func listed(_ parts: [String]) -> String {
        guard parts.count > 1 else { return parts.first ?? "" }
        return parts.dropLast().joined(separator: ", ") + " and " + parts.last!
    }
}

/// Turns the share sheet's activity type into a short channel name for the stats.
enum ShareChannel {
    static func name(for activityType: String?) -> String {
        guard let type = activityType?.lowercased() else { return "other" }
        let known: [(String, String)] = [
            ("whatsapp", "whatsapp"), ("instagram", "instagram"), ("facebook", "facebook"),
            ("messenger", "messenger"), ("twitter", "x"), ("com.atebits", "x"), ("x.com", "x"),
            ("telegram", "telegram"), ("snapchat", "snapchat"), ("threads", "threads"),
            ("tiktok", "tiktok"), ("linkedin", "linkedin"), ("pinterest", "pinterest"),
            ("activity.message", "messages"), ("activity.mail", "mail"), ("google.gmail", "mail"),
            ("savetocameraroll", "save_image"), ("copytopasteboard", "copy"), ("airdrop", "airdrop"),
            ("slack", "slack"), ("discord", "discord"), ("reddit", "reddit"),
        ]
        return known.first { type.contains($0.0) }?.1 ?? "other"
    }
}
