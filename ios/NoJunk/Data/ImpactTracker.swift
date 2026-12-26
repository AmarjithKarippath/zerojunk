import Foundation
import Observation

/// What the app sends to ZeroJunk when the user says yes to "Share stats": what they scanned,
/// bought, put back and swapped, tagged with a random install ID (no name, no device ID).
/// Nothing is sent before that yes, and "Don't share" or "Delete my data" stop it at once.
///
/// The question comes at a moment that shows the value: right after the user's first Put back
/// or Bought. Until they answer, events are only held in memory; a yes sends them (so that first
/// action counts), a no throws them away.
///
/// Swap detection runs on the phone either way, so the "Nice swap" moment works for everyone.
@MainActor
@Observable
final class ImpactTracker {
    enum Consent: String, Sendable { case unknown, granted, denied }

    /// A Bad or Ugly product the user put back, kept for 30 minutes to spot a swap.
    struct PutBack: Codable, Hashable, Sendable {
        var barcode: String
        var name: String
        var categories: [String]
        var at: Date
        /// Kept so a swap can be shared as "58 → 95". Missing in put backs saved by older builds.
        var score: Int? = nil
    }

    /// Put backs and swaps, counted on the phone for the month card whether or not the user shares stats.
    struct LocalAction: Codable, Hashable, Sendable {
        enum Kind: String, Codable, Sendable { case putBack, swap }
        var kind: Kind
        var at: Date
    }

    /// A one-time prompt to share, shown at a proud moment.
    enum ShareNudge: Equatable, Sendable {
        /// The user has just put back their third junk product.
        case putBacks(Int)
    }

    /// Why the consent sheet is up, so it can speak to what the user just did.
    enum Moment: Equatable, Sendable {
        case putBack(String)
        case boughtGood(String)
        case bought
        /// Fallback for people who look products up but never tap Put back or Bought.
        case scans
    }

    var consent: Consent {
        didSet {
            defaults.set(consent.rawValue, forKey: Keys.consent)
            if consent == .granted {
                let held = heldEvents
                heldEvents.removeAll()
                held.forEach(enqueue)
            } else {
                heldEvents.removeAll()
                pending.removeAll()
                savePending()
            }
            if consent != .unknown { consentMoment = nil }
        }
    }
    /// Set when it's time to ask; RootView shows the consent sheet while it's non-nil.
    var consentMoment: Moment?
    private(set) var installID: UUID
    /// The email the user gave for better picks, kept so About can show it.
    private(set) var email: String?
    private(set) var marketingOK: Bool
    private(set) var pending: [Event] = []
    /// Put backs and swaps on this phone, newest last. Never sent anywhere.
    private(set) var localLog: [LocalAction] = []
    /// Set when it's time for the one-time "share your progress" toast.
    var shareNudge: ShareNudge?

    /// How long after a put back a Good buy still counts as its swap.
    nonisolated static let swapWindow: TimeInterval = 30 * 60
    static let endpoint = URL(string: "https://www.zerojunk.co/api/v1/")!

    private let defaults: UserDefaults
    private let session: URLSession
    private let baseURL: URL
    private var recentPutBacks: [PutBack] = []
    /// Events from before the user answered, never written to disk or sent unless they say yes.
    private var heldEvents: [Event] = []
    private var scansThisSession = 0
    private var flushTask: Task<Void, Never>?
    private var isFlushing = false
    private let queueLimit = 1000

    init(defaults: UserDefaults = .standard, session: URLSession = .shared, baseURL: URL? = nil) {
        self.defaults = defaults
        self.session = session
        #if DEBUG
        // e.g. -analyticsBaseURL http://127.0.0.1:8787/api/v1/ to test against `wrangler dev`.
        self.baseURL = baseURL ?? defaults.string(forKey: "analyticsBaseURL").flatMap(URL.init(string:)) ?? Self.endpoint
        #else
        self.baseURL = baseURL ?? Self.endpoint
        #endif
        consent = Consent(rawValue: defaults.string(forKey: Keys.consent) ?? "") ?? .unknown
        let id = defaults.string(forKey: Keys.installID).flatMap(UUID.init(uuidString:)) ?? UUID()
        defaults.set(id.uuidString, forKey: Keys.installID)
        installID = id
        email = defaults.string(forKey: Keys.email)
        marketingOK = defaults.bool(forKey: Keys.marketing)
        if let data = defaults.data(forKey: Keys.queue), let saved = try? JSONDecoder.iso.decode([Event].self, from: data) {
            pending = saved
        }
        if let data = defaults.data(forKey: Keys.putBacks), let saved = try? JSONDecoder.iso.decode([PutBack].self, from: data) {
            recentPutBacks = saved
        }
        if let data = defaults.data(forKey: Keys.localLog), let saved = try? JSONDecoder.iso.decode([LocalAction].self, from: data) {
            localLog = saved
        }
    }

    // MARK: - What the user did

    func scanned(_ product: Product, _ result: ScoreResult, at date: Date = .now) {
        record(.scan, product, result, at: date)
        scansThisSession += 1
        if scansThisSession >= 3 { askIfUnanswered(.scans) }
    }

    /// A barcode Open Food Facts doesn't have yet, so we know which products to add.
    func notFound(barcode: String, at date: Date = .now) {
        enqueue(Event(type: .notFound, at: date, product: .init(barcode: barcode)))
    }

    func putBack(_ product: Product, _ result: ScoreResult, at date: Date = .now) {
        record(.putBack, product, result, at: date)
        askIfUnanswered(.putBack(product.name))
        prunePutBacks(now: date)
        recentPutBacks.append(PutBack(barcode: product.barcode, name: product.name, categories: product.categoryTags, at: date, score: result.score))
        savePutBacks()
        logLocal(.putBack, at: date)
        let total = localLog.count { $0.kind == .putBack }
        if total >= Self.putBackNudgeAt, !defaults.bool(forKey: Keys.nudgedPutBacks) {
            defaults.set(true, forKey: Keys.nudgedPutBacks)
            shareNudge = .putBacks(total)
        }
    }

    /// Records a Bought tap. Returns the put-back product this one replaced, if it was a swap.
    @discardableResult
    func bought(_ product: Product, _ result: ScoreResult, at date: Date = .now) -> PutBack? {
        record(.bought, product, result, at: date)
        askIfUnanswered(result.verdict == .good ? .boughtGood(product.name) : .bought)
        prunePutBacks(now: date)
        guard let replaced = Self.swapMatch(for: product, verdict: result.verdict, at: date, among: recentPutBacks) else { return nil }
        recentPutBacks.removeAll { $0 == replaced } // each put back counts as one swap at most
        savePutBacks()
        record(.swap, product, result, at: date, from: replaced.barcode)
        logLocal(.swap, at: date)
        return replaced
    }

    // MARK: - Sharing

    /// The toast after this many put backs in all.
    static let putBackNudgeAt = 3

    /// True the first time it's asked, so the first swap's share button can stand out once.
    func takeFirstSwapNudge() -> Bool {
        guard !defaults.bool(forKey: Keys.nudgedSwap) else { return false }
        defaults.set(true, forKey: Keys.nudgedSwap)
        return true
    }

    /// Put backs or swaps in the calendar month of `date`.
    func localCount(_ kind: LocalAction.Kind, inMonthOf date: Date = .now, calendar: Calendar = .current) -> Int {
        localLog.count { $0.kind == kind && calendar.isDate($0.at, equalTo: date, toGranularity: .month) }
    }

    func monthStats(_ summary: MonthlySummary, calendar: Calendar = .current) -> MonthStats {
        MonthStats(month: summary.month, good: summary.count(.good), bad: summary.count(.bad), ugly: summary.count(.ugly),
                   putBacks: localCount(.putBack, inMonthOf: summary.month, calendar: calendar),
                   swaps: localCount(.swap, inMonthOf: summary.month, calendar: calendar))
    }

    /// The user shared a card (the share sheet reported it as done). Counted only with Share stats on.
    func shared(_ kind: ShareKind, channel: String, product: Product? = nil, result: ScoreResult? = nil, from: String? = nil, at date: Date = .now) {
        let info: Event.ProductInfo
        if let product, let result { info = .init(product, result) } else { info = .init(barcode: "") }
        enqueue(Event(type: .share, at: date, product: info, fromBarcode: from, card: kind.rawValue, channel: channel))
    }

    /// The most recent put back that a Good product bought at `date` replaces: within the swap
    /// window and sharing a food category (ignoring catch-all tags such as "plant-based foods").
    nonisolated static func swapMatch(for product: Product, verdict: Verdict, at date: Date, among putBacks: [PutBack]) -> PutBack? {
        guard verdict == .good else { return nil }
        let mine = specificCategories(product.categoryTags)
        guard !mine.isEmpty else { return nil }
        return putBacks
            .filter { $0.barcode != product.barcode && date.timeIntervalSince($0.at) >= 0 && date.timeIntervalSince($0.at) <= swapWindow }
            .filter { !mine.isDisjoint(with: specificCategories($0.categories)) }
            .max { $0.at < $1.at }
    }

    nonisolated static func specificCategories(_ tags: [String]) -> Set<String> {
        let broad: Set<String> = [
            "en:plant-based-foods-and-beverages", "en:plant-based-foods", "en:foods", "en:groceries",
            "en:beverages-and-beverages-preparations", "en:food-additives", "en:dietary-supplements",
        ]
        return Set(tags).subtracting(broad)
    }

    // MARK: - Products added by users

    /// Sends a product the user added from label photos (text only, never the photos), so it can
    /// be added for everyone. It's tied to the install ID only if the user shares stats.
    func submitProduct(_ product: UserProduct, result: ScoreResult) async {
        let body = SubmissionBody(
            userId: consent == .granted ? installID.uuidString.lowercased() : nil,
            product: .init(barcode: product.barcode, name: product.name, brand: product.brand, quantity: product.quantity,
                           ingredients: product.ingredientsText, isDrink: product.isDrink, nutrients: product.nutrients,
                           score: result.score, verdict: result.verdict)
        )
        try? await post("products", body: body)
    }

    // MARK: - Email and deletion

    /// Saves (or with nil, removes) the email the user gave for better picks.
    func saveEmail(_ newEmail: String?, marketingOK newMarketing: Bool) async throws {
        let clean = newEmail?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let value = (clean?.isEmpty ?? true) ? nil : clean
        try await post("profile", body: ProfileBody(userId: installID.uuidString.lowercased(), email: value, marketingOk: value != nil && newMarketing))
        email = value
        marketingOK = value != nil && newMarketing
        defaults.set(email, forKey: Keys.email)
        defaults.set(marketingOK, forKey: Keys.marketing)
    }

    /// Erases everything sent from this install, then starts afresh with a new ID and sharing off.
    func deleteMyData() async throws {
        try await post("delete", body: DeleteBody(userId: installID.uuidString.lowercased()))
        flushTask?.cancel()
        consent = .denied
        installID = UUID()
        defaults.set(installID.uuidString, forKey: Keys.installID)
        email = nil
        marketingOK = false
        defaults.removeObject(forKey: Keys.email)
        defaults.removeObject(forKey: Keys.marketing)
    }

    // MARK: - Sending

    /// Sends queued events in batches of 100. Failed batches stay queued for next time.
    func flush() async {
        guard consent == .granted, !isFlushing, !pending.isEmpty else { return }
        isFlushing = true
        defer { isFlushing = false }
        while consent == .granted, !pending.isEmpty {
            let batch = Array(pending.prefix(100))
            let body = EventsBody(user: .init(id: installID.uuidString.lowercased(), appVersion: Self.appVersion), events: batch)
            do {
                try await post("events", body: body)
            } catch {
                return
            }
            let sent = Set(batch.map(\.id))
            pending.removeAll { sent.contains($0.id) }
            savePending()
        }
    }

    private func record(_ type: Event.Kind, _ product: Product, _ result: ScoreResult, at date: Date, from: String? = nil) {
        enqueue(Event(type: type, at: date, product: .init(product, result), fromBarcode: from))
    }

    private func askIfUnanswered(_ moment: Moment) {
        if consent == .unknown, consentMoment == nil { consentMoment = moment }
    }

    private func enqueue(_ event: Event) {
        if consent == .unknown {
            heldEvents.append(event)
            if heldEvents.count > 50 { heldEvents.removeFirst() }
            return
        }
        guard consent == .granted else { return }
        pending.append(event)
        if pending.count > queueLimit { pending.removeFirst(pending.count - queueLimit) }
        savePending()
        // Wait a few seconds so a scan, put back and swap usually go up in one request.
        flushTask?.cancel()
        flushTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            await self?.flush()
        }
    }

    private func post(_ path: String, body: some Encodable) async throws {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("ZeroJunk-iOS/\(Self.appVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 20
        request.httpBody = try JSONEncoder.iso.encode(body)
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    private func logLocal(_ kind: LocalAction.Kind, at date: Date) {
        localLog.append(LocalAction(kind: kind, at: date))
        if localLog.count > 5000 { localLog.removeFirst(localLog.count - 5000) }
        defaults.set(try? JSONEncoder.iso.encode(localLog), forKey: Keys.localLog)
    }

    private func prunePutBacks(now: Date) {
        recentPutBacks.removeAll { now.timeIntervalSince($0.at) > Self.swapWindow }
    }

    private func savePending() {
        defaults.set(try? JSONEncoder.iso.encode(pending), forKey: Keys.queue)
    }

    private func savePutBacks() {
        defaults.set(try? JSONEncoder.iso.encode(recentPutBacks), forKey: Keys.putBacks)
    }

    private static var appVersion: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "1.0") (\(info?["CFBundleVersion"] as? String ?? "1"))"
    }

    private enum Keys {
        static let consent = "analytics.consent"
        static let installID = "analytics.installID"
        static let queue = "analytics.queue.v1"
        static let putBacks = "analytics.putBacks.v1"
        static let email = "analytics.email"
        static let marketing = "analytics.marketingOK"
        static let localLog = "impact.localLog.v1"
        static let nudgedPutBacks = "share.nudged.putBacks"
        static let nudgedSwap = "share.nudged.swap"
    }
}

extension ImpactTracker {
    struct Event: Codable, Hashable, Sendable, Identifiable {
        enum Kind: String, Codable, Sendable {
            case scan, bought, swap, share
            case putBack = "put_back"
            case notFound = "not_found"
        }

        struct ProductInfo: Codable, Hashable, Sendable {
            var barcode: String
            var name: String
            var brand: String?
            var quantity: String?
            var categories: [String]
            var nova: Int?
            /// Nil for a barcode that wasn't found.
            var score: Int?
            var verdict: Verdict?

            init(barcode: String) {
                self.barcode = barcode
                name = ""
                categories = []
            }

            init(_ product: Product, _ result: ScoreResult) {
                barcode = product.barcode
                name = product.name
                brand = product.brand
                quantity = product.quantity
                categories = product.categoryTags
                nova = product.novaGroup
                score = result.score
                verdict = result.verdict
            }
        }

        var id = UUID()
        var type: Kind
        var at: Date
        var product: ProductInfo
        var fromBarcode: String?
        /// For shares: which card (warn, recommend, swap, month) and where it went (whatsapp, messages…).
        var card: String?
        var channel: String?
    }

    private struct EventsBody: Encodable {
        struct User: Encodable { var id: String; var appVersion: String }
        var user: User
        var events: [Event]
    }

    private struct ProfileBody: Encodable {
        var userId: String
        var email: String?
        var marketingOk: Bool

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(userId, forKey: .userId)
            try c.encode(email, forKey: .email) // send null explicitly to remove an email
            try c.encode(marketingOk, forKey: .marketingOk)
        }
        enum CodingKeys: String, CodingKey { case userId, email, marketingOk }
    }

    private struct DeleteBody: Encodable { var userId: String }

    private struct SubmissionBody: Encodable {
        struct Item: Encodable {
            var barcode: String
            var name: String
            var brand: String?
            var quantity: String?
            var ingredients: String?
            var isDrink: Bool
            var nutrients: Nutrients
            var score: Int
            var verdict: Verdict
        }
        var userId: String?
        var product: Item
    }
}

private extension JSONEncoder {
    static var iso: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

private extension JSONDecoder {
    static var iso: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
