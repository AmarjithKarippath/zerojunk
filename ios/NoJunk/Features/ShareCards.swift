import LinkPresentation
import SwiftUI
import UIKit

/// What to share. Each case becomes a 1080 × 1350 card image plus a short message with a link.
enum ShareCard {
    case product(Product, ScoreResult)
    case swap(ImpactTracker.PutBack, Product, ScoreResult)
    case month(MonthStats)

    var kind: ShareKind {
        switch self {
        case .product(_, let result): result.verdict == .good ? .recommend : .warn
        case .swap: .swap
        case .month: .month
        }
    }
}

// MARK: - Sharing flow

/// Builds the card on the phone, opens the share sheet and, if the user went through with it,
/// counts the share (only sent for people who share stats).
@MainActor
enum ShareFlow {
    struct Prepared {
        var image: UIImage
        var content: ShareContent
        var title: String
    }

    static func share(_ card: ShareCard, impact: ImpactTracker) async {
        let prepared = await prepare(card)
        SharePresenter.present(prepared) { activity in
            let channel = ShareChannel.name(for: activity)
            switch card {
            case .product(let product, let result):
                impact.shared(prepared.content.kind, channel: channel, product: product, result: result)
            case .swap(let old, let product, let result):
                impact.shared(.swap, channel: channel, product: product, result: result, from: old.barcode)
            case .month:
                impact.shared(.month, channel: channel)
            }
        }
    }

    static func prepare(_ card: ShareCard) async -> Prepared {
        switch card {
        case .product(let product, let result):
            var alternative: Alternative?
            if result.verdict != .good {
                // Only suggestions already loaded on screen, so the share sheet opens at once.
                alternative = await AlternativesFinder.shared.alternatives(to: product, score: result.score, limit: 1, cachedOnly: true)?.first
            }
            let photoURL = product.imageURL, altURL = alternative?.product.imageURL
            async let photo = loadImage(photoURL)
            async let altPhoto = loadImage(altURL)
            let view = ProductShareCard(product: product, result: result, photo: await photo,
                                        alternative: alternative, alternativePhoto: await altPhoto)
            return Prepared(image: render(view),
                            content: ShareText.product(product, result, alternative: alternative),
                            title: "\(product.name): \(result.score)/100 on ZeroJunk")
        case .swap(let old, let product, let result):
            let view = SwapShareCard(old: old, product: product, result: result, photo: await loadImage(product.imageURL))
            return Prepared(image: render(view), content: ShareText.swap(from: old, to: product, result),
                            title: "My swap on ZeroJunk")
        case .month(let stats):
            return Prepared(image: render(MonthShareCard(stats: stats)), content: ShareText.month(stats),
                            title: "My \(stats.month.formatted(.dateTime.month(.wide))) with ZeroJunk")
        }
    }

    /// Draws a card at 3× (1080 × 1350 pixels), always in light mode so it looks the same everywhere.
    static func render(_ view: some View) -> UIImage {
        let renderer = ImageRenderer(content: view
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large))
        renderer.scale = 3
        return renderer.uiImage ?? UIImage()
    }

    /// Product photos: from Open Food Facts, or the user's own photo for products they added.
    static func loadImage(_ url: URL?) async -> UIImage? {
        guard let url else { return nil }
        if url.isFileURL { return UIImage(contentsOfFile: url.path) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }
        return UIImage(data: data)
    }
}

/// Opens the system share sheet over whatever is on screen.
@MainActor
enum SharePresenter {
    /// `completed` gets the activity type when the user actually shared, never when they cancelled.
    static func present(_ prepared: ShareFlow.Prepared, completed: @escaping @MainActor (String?) -> Void) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let root = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController else { return }
        var top = root
        while let next = top.presentedViewController { top = next }

        let image = ShareImageSource(image: prepared.image, title: prepared.title)
        let controller = UIActivityViewController(activityItems: [image, prepared.content.message], applicationActivities: nil)
        controller.excludedActivityTypes = [.assignToContact, .addToReadingList, .openInIBooks, .print]
        controller.completionWithItemsHandler = { type, done, _, _ in
            guard done else { return }
            let raw = type?.rawValue
            MainActor.assumeIsolated { completed(raw) }
        }
        if let popover = controller.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        top.present(controller, animated: true)
    }
}

/// The card image, with a title and thumbnail for the top of the share sheet.
private final class ShareImageSource: NSObject, UIActivityItemSource {
    let image: UIImage
    let title: String

    init(image: UIImage, title: String) {
        self.image = image
        self.title = title
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any { image }

    func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? { image }

    func activityViewController(_ activityViewController: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?) -> String { title }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        metadata.imageProvider = NSItemProvider(object: image)
        metadata.iconProvider = NSItemProvider(object: image)
        return metadata
    }
}

// MARK: - Buttons

/// A button that builds a card and opens the share sheet, with a spinner while the card is made.
struct ShareButton<Label: View>: View {
    let card: () -> ShareCard
    var onShare: () -> Void = {}
    @ViewBuilder let label: () -> Label

    @Environment(ImpactTracker.self) private var impact
    @State private var busy = false

    var body: some View {
        Button {
            guard !busy else { return }
            busy = true
            onShare()
            Task {
                await ShareFlow.share(card(), impact: impact)
                busy = false
            }
        } label: {
            label()
                .opacity(busy ? 0 : 1)
                .overlay { if busy { ProgressView() } }
        }
        .disabled(busy)
    }
}

/// A list row that gives the reason to share, e.g. "Know someone who buys this? Warn them."
struct ShareReasonRow: View {
    let kind: ShareKind
    var detail: String? = nil
    let card: () -> ShareCard

    private var accent: Color {
        switch kind {
        case .warn: Theme.ugly
        case .recommend, .swap: Theme.good
        case .month: Theme.brand
        }
    }

    var body: some View {
        ShareButton(card: card) {
            HStack(spacing: 12) {
                Image(systemName: kind == .warn ? "exclamationmark.bubble.fill" : "heart.text.square.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.reason)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(kind.buttonTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accent)
                    if let detail {
                        Text(detail).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "square.and.arrow.up")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(accent)
                    .frame(width: 36, height: 36)
                    .background(accent.opacity(0.12), in: Circle())
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(kind.reason) \(kind.buttonTitle)")
    }
}

/// One-time toast after the third put back: "That's 3 junk products left on the shelf!"
struct ShareNudgeToast: View {
    let count: Int
    let card: () -> ShareCard
    let close: () -> Void

    @State private var pop = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "hand.thumbsup.fill")
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.good, in: Circle())
                .symbolEffect(.bounce, value: pop)
            VStack(alignment: .leading, spacing: 2) {
                Text("That's \(count) junk products left on the shelf!")
                    .font(.subheadline.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Share your progress and inspire a friend.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            ShareButton(card: card, onShare: close) {
                Text("Share").font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
            Button(action: close) {
                Image(systemName: "xmark").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .padding(.horizontal, 12)
        .onAppear { pop = true }
        .sensoryFeedback(.success, trigger: pop)
    }
}

// MARK: - Card designs (360 × 450 points, drawn at 3×)

private struct CardShell<Content: View>: View {
    let chip: String
    let chipIcon: String
    let accent: Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image("BrandMark")
                    .resizable()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                Text("ZeroJunk")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.brand)
                Spacer()
                Label(chip, systemImage: chipIcon)
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(0.6)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(accent, in: Capsule())
            }
            .padding(.bottom, 14)

            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            HStack(spacing: 8) {
                Image(systemName: "barcode.viewfinder")
                Text(ShareText.footer)
            }
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(Theme.brand, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(20)
        .frame(width: 360, height: 450)
        .background(
            LinearGradient(colors: [accent.opacity(0.16), Color.white], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.55))
        )
        .background(Color.white)
    }
}

private struct ProductPhoto: View {
    let image: UIImage?
    var size: CGFloat = 64

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit().padding(4)
            } else {
                Image(systemName: "takeoutbag.and.cup.and.straw").font(.system(size: size * 0.4)).foregroundStyle(.tertiary)
            }
        }
        .frame(width: size, height: size)
        .background(Color.white, in: RoundedRectangle(cornerRadius: size * 0.2, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: size * 0.2, style: .continuous).stroke(Color.black.opacity(0.08)))
    }
}

private struct ProductShareCard: View {
    let product: Product
    let result: ScoreResult
    let photo: UIImage?
    let alternative: Alternative?
    let alternativePhoto: UIImage?

    private var isGood: Bool { result.verdict == .good }

    var body: some View {
        CardShell(chip: isGood ? "GOOD FIND" : "HEADS UP",
                  chipIcon: isGood ? "hand.thumbsup.fill" : "exclamationmark.triangle.fill",
                  accent: result.verdict.color) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    ProductPhoto(image: photo, size: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(product.name).font(.system(size: 18, weight: .bold)).lineLimit(2)
                        if let brand = product.brand {
                            Text(brand).font(.system(size: 14)).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                }

                HStack(spacing: 16) {
                    ScoreRing(score: result.score, verdict: result.verdict, size: 92, lineWidth: 10)
                        .padding(.leading, 5)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(result.verdict.title)
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundStyle(result.verdict.color)
                        Text(result.verdict.tagline)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                let reasons = ShareText.highlights(result, limit: alternative == nil ? 3 : 2)
                if !reasons.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(isGood ? "WHY IT'S GOOD" : "WATCH OUT FOR")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(0.6)
                            .foregroundStyle(.secondary)
                        ForEach(reasons) { finding in
                            HStack(spacing: 8) {
                                Image(systemName: isGood ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                    .foregroundStyle(finding.risk?.color ?? Theme.good)
                                Text(finding.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                            }
                        }
                    }
                }

                if let alternative {
                    HStack(spacing: 10) {
                        ProductPhoto(image: alternativePhoto, size: 40)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("TRY INSTEAD").font(.system(size: 10, weight: .heavy)).tracking(0.6).foregroundStyle(Theme.good)
                            Text(alternative.product.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Text("\(alternative.result.score)")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(Theme.good, in: Circle())
                    }
                    .padding(8)
                    .background(Theme.good.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    Spacer(minLength: 0)
                    CardClosingLine(text: isGood ? "Worth a spot in your basket." : "Think twice before it goes in the basket.")
                }
            }
        }
    }
}

/// A short line at the bottom of a card, above the footer.
private struct CardClosingLine: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .italic()
            .foregroundStyle(.secondary)
            .padding(.bottom, 12)
    }
}

private struct SwapShareCard: View {
    let old: ImpactTracker.PutBack
    let product: Product
    let result: ScoreResult
    let photo: UIImage?

    private var gain: Int? { old.score.map { result.score - $0 } }

    var body: some View {
        CardShell(chip: "NICE SWAP", chipIcon: "arrow.triangle.swap", accent: Theme.good) {
            VStack(alignment: .leading, spacing: 12) {
                Text("I swapped junk for real food")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)

                row(label: "PUT BACK", name: old.name, score: old.score, color: old.score.map { Verdict(score: $0).color } ?? Theme.ugly, strike: true)
                Image(systemName: "arrow.down")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(Theme.good)
                    .frame(width: 48)
                row(label: "BOUGHT INSTEAD", name: product.name, score: result.score, color: Theme.good, strike: false)

                if let gain, gain > 0 {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("+\(gain)").font(.system(size: 46, weight: .heavy, design: .rounded)).foregroundStyle(Theme.good)
                        Text("points better").font(.system(size: 17, weight: .semibold)).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                CardClosingLine(text: "Small swaps add up.")
            }
        }
    }

    private func row(label: String, name: String, score: Int?, color: Color, strike: Bool) -> some View {
        HStack(spacing: 12) {
            Text(score.map(String.init) ?? "–")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(color, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.system(size: 10, weight: .heavy)).tracking(0.6).foregroundStyle(.secondary)
                Text(name)
                    .font(.system(size: 16, weight: .semibold))
                    .strikethrough(strike, color: .secondary)
                    .foregroundStyle(strike ? .secondary : .primary)
                    .lineLimit(2)
            }
            if !strike, let photo {
                Spacer(minLength: 4)
                ProductPhoto(image: photo, size: 48)
            }
        }
    }
}

private struct MonthShareCard: View {
    let stats: MonthStats

    var body: some View {
        CardShell(chip: stats.month.formatted(.dateTime.month(.wide).year()).uppercased(), chipIcon: "calendar", accent: Theme.brand) {
            VStack(alignment: .leading, spacing: 16) {
                Text("My month of eating better")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)

                if stats.bought > 0 {
                    HStack(spacing: 18) {
                        ZStack {
                            StaticDoughnut(counts: [(.good, stats.good), (.bad, stats.bad), (.ugly, stats.ugly)])
                            VStack(spacing: 0) {
                                Text("\(stats.goodPercent)%").font(.system(size: 26, weight: .heavy, design: .rounded))
                                Text("Good").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 118, height: 118)
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach([(Verdict.good, stats.good), (.bad, stats.bad), (.ugly, stats.ugly)], id: \.0) { verdict, count in
                                HStack(spacing: 8) {
                                    Circle().fill(verdict.color).frame(width: 10, height: 10)
                                    Text(verdict.title).font(.system(size: 15, weight: .semibold))
                                    Spacer(minLength: 4)
                                    Text("\(count)").font(.system(size: 15, weight: .bold).monospacedDigit())
                                }
                            }
                            Text("\(stats.bought) \(stats.bought == 1 ? "product" : "products") bought")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                HStack(spacing: 10) {
                    tile(value: stats.putBacks, label: stats.putBacks == 1 ? "junk product\nput back" : "junk products\nput back",
                         icon: "arrow.uturn.backward", color: Theme.ugly)
                    tile(value: stats.swaps, label: stats.swaps == 1 ? "healthier\nswap" : "healthier\nswaps",
                         icon: "arrow.triangle.swap", color: Theme.good)
                }
                Spacer(minLength: 0)
                CardClosingLine(text: "Every put back counts.")
            }
        }
    }

    private func tile(value: Int, label: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundStyle(color)
                Text("\(value)").font(.system(size: 30, weight: .heavy, design: .rounded))
            }
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// A still Good / Bad / Ugly ring for the month card.
private struct StaticDoughnut: View {
    let counts: [(Verdict, Int)]
    private let lineWidth: CGFloat = 18

    var body: some View {
        let total = Double(counts.map(\.1).reduce(0, +))
        let present = counts.filter { $0.1 > 0 }
        ZStack {
            Circle().stroke(Color(white: 0.92), lineWidth: lineWidth)
            ForEach(Array(present.enumerated()), id: \.offset) { index, item in
                let start = present.prefix(index).map { Double($0.1) }.reduce(0, +) / max(total, 1)
                let end = start + Double(item.1) / max(total, 1)
                Circle()
                    .trim(from: start, to: present.count > 1 ? max(start, end - 0.012) : end)
                    .stroke(item.0.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(lineWidth / 2)
    }
}

#if DEBUG
/// Debug-only: writes sample cards to a folder, for checking the designs.
/// Launch with `-shareCardsDir /path/to/folder`.
@MainActor
enum ShareCardPreviews {
    static func exportIfAsked() async {
        guard let dir = UserDefaults.standard.string(forKey: "shareCardsDir") else { return }
        let folder = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let junk = Product(barcode: "0016000275287", name: "Honey Nut Cheerios", brand: "General Mills",
                           ingredientsText: "Whole grain oats, sugar, oat bran, corn starch, honey, brown sugar syrup, salt, tripotassium phosphate, canola oil, natural almond flavor, vitamin E",
                           additiveTags: ["en:e340"], categoryTags: ["en:breakfast-cereals"], novaGroup: 4,
                           nutrients: Nutrients(energyKcal: 393, sugars: 32, saturatedFat: 1, salt: 1.2, fiber: 7, protein: 8))
        let good = Product(barcode: "5099999000017", name: "Organic Jumbo Oats", brand: "Hedgerow Mills",
                           ingredientsText: "Organic jumbo oat flakes", labelTags: ["en:organic"], categoryTags: ["en:breakfast-cereals"], novaGroup: 1,
                           nutrients: Nutrients(energyKcal: 372, sugars: 1.1, saturatedFat: 1.2, salt: 0.01, fiber: 9.3, protein: 12))
        let junkResult = NoJunkScorer.score(junk), goodResult = NoJunkScorer.score(good)
        let alt = Alternative(product: good, result: goodResult)
        let old = ImpactTracker.PutBack(barcode: junk.barcode, name: junk.name, categories: [], at: .now, score: junkResult.score)
        let stats = MonthStats(month: .now, good: 9, bad: 3, ugly: 1, putBacks: 14, swaps: 6)

        let cards: [(String, any View)] = [
            ("warn", ProductShareCard(product: junk, result: junkResult, photo: nil, alternative: alt, alternativePhoto: nil)),
            ("warn-no-alt", ProductShareCard(product: junk, result: junkResult, photo: nil, alternative: nil, alternativePhoto: nil)),
            ("recommend", ProductShareCard(product: good, result: goodResult, photo: nil, alternative: nil, alternativePhoto: nil)),
            ("swap", SwapShareCard(old: old, product: good, result: goodResult, photo: nil)),
            ("month", MonthShareCard(stats: stats)),
            ("month-no-buys", MonthShareCard(stats: MonthStats(month: .now, good: 0, bad: 0, ugly: 0, putBacks: 3, swaps: 0))),
        ]
        for (name, view) in cards {
            let image = ShareFlow.render(AnyView(view))
            try? image.pngData()?.write(to: folder.appending(path: "\(name).png"))
        }
        print("Share cards written to \(folder.path): \(ShareText.product(junk, junkResult, alternative: alt).message)")
    }
}
#endif
