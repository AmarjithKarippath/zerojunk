import SwiftUI

/// Loads a product by barcode, scores it and shows the result.
struct ProductScreen: View {
    let barcode: String
    /// False when opened from History: the item is already recorded, so no Scan another / Bought.
    var showsActions = true

    @Environment(AppRouter.self) private var router
    @Environment(ImpactTracker.self) private var impact
    @Environment(UserProductStore.self) private var userProducts
    @State private var phase: Phase = .loading
    @State private var addingProduct = false
    /// True when the result comes from a product the user added from label photos.
    @State private var isUserAdded = false

    enum Phase {
        case loading
        case loaded(Product, ScoreResult)
        case notFound
        case failed(String)
    }

    var body: some View {
        Group {
            switch phase {
            case .loading:
                ProgressView("Checking the label…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded(let product, let result):
                ProductResultView(product: product, result: result, showsAlternatives: !isUserAdded)
                    .safeAreaInset(edge: .bottom) {
                        if showsActions { ResultActions(product: product, result: result) }
                    }
            case .notFound:
                ContentUnavailableView {
                    Label("Product not found", systemImage: "questionmark.square.dashed")
                } description: {
                    Text("Barcode \(barcode) isn't in our database yet. Photograph the label and we'll score it for you now, and add it for everyone.")
                } actions: {
                    VStack(spacing: 10) {
                        Button("Add this product", systemImage: "camera.viewfinder") { addingProduct = true }
                            .buttonStyle(.borderedProminent)
                        Button("Scan another", systemImage: "barcode.viewfinder") { router.scanAnother() }
                            .buttonStyle(.bordered)
                    }
                    .controlSize(.large)
                }
                .sheet(isPresented: $addingProduct) {
                    AddProductView(barcode: barcode) { Task { await load() } }
                }
            case .failed(let message):
                ContentUnavailableView {
                    Label("Couldn't load product", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try again") { Task { await load() } }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if case .loaded(let product, let result) = phase {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareButton(card: { .product(product, result) }) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share this score")
                }
            }
        }
        .task(id: barcode) { await load() }
    }

    private func load() async {
        phase = .loading
        do {
            let product = try await OpenFoodFactsClient.shared.product(barcode: barcode)
            let result = NoJunkScorer.score(product)
            phase = .loaded(product, result)
            if showsActions { impact.scanned(product, result) }
        } catch OpenFoodFactsClient.LookupError.notFound {
            // Still missing from the database either way, so it stays on the missing list.
            if showsActions { impact.notFound(barcode: barcode) }
            if let mine = userProducts.product(for: barcode) {
                var result = NoJunkScorer.score(mine)
                result.dataNotes.insert("You added this product from its label. Thanks! Check the values against the pack.", at: 0)
                isUserAdded = true
                phase = .loaded(mine, result)
            } else {
                phase = .notFound
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}

/// Pinned under a result. Good products: Scan another or Bought. Bad and Ugly products:
/// Put back (counts as a rejection, then opens the scanner) or Bought.
/// A Good product bought soon after putting back a similar junk one counts as a swap.
struct ResultActions: View {
    let product: Product
    let result: ScoreResult

    @Environment(CartStore.self) private var cart
    @Environment(AppRouter.self) private var router
    @Environment(ImpactTracker.self) private var impact
    @State private var added = 0
    @State private var shown = false
    @State private var swapped: ImpactTracker.PutBack?
    @State private var putBack = false

    private var isJunk: Bool { result.verdict != .good }

    var body: some View {
        VStack(spacing: 10) {
            if let swapped {
                SwapBanner(replaced: swapped, product: product, result: result)
                    .transition(.move(edge: .bottom).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
            }
            HStack(spacing: 10) {
                if isJunk {
                    Button {
                        impact.putBack(product, result)
                        putBack = true
                        Task {
                            try? await Task.sleep(for: .milliseconds(350))
                            router.scanAnother()
                        }
                    } label: {
                        Label("Put back", systemImage: putBack ? "checkmark" : "arrow.uturn.backward")
                            .symbolEffect(.bounce, value: putBack)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.ugly)
                    .disabled(putBack || added > 0)
                    .accessibilityHint("Leaves this product on the shelf and opens the scanner")
                } else {
                    Button { router.scanAnother() } label: {
                        Label("Scan another", systemImage: "barcode.viewfinder")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    cart.add(product, result: result)
                    let replaced = impact.bought(product, result)
                    added += 1
                    if let replaced { withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { swapped = replaced } }
                } label: {
                    Label(added == 0 ? "Bought" : "Bought ×\(added)",
                          systemImage: added == 0 ? "cart.badge.plus" : "checkmark")
                        .symbolEffect(.bounce, value: added)
                        .frame(maxWidth: .infinity)
                        .contentTransition(.numericText())
                }
                .buttonStyle(.borderedProminent)
                .disabled(putBack)
                .accessibilityHint(added == 0 ? "Marks this product as bought and adds it to your history" : "Adds one more to your history")
            }
        }
        .controlSize(.large)
        .labelStyle(.titleAndIcon)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
        .sensoryFeedback(.success, trigger: added)
        .sensoryFeedback(.impact(weight: .medium), trigger: putBack)
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: added)
        // Slide up from the bottom edge once the result has loaded.
        .offset(y: shown ? 0 : 90)
        .opacity(shown ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.82).delay(0.2)) { shown = true }
        }
    }
}

/// "Nice swap!" shown when a Good buy replaces a product the user just put back, with a
/// share button that stands out the very first time.
private struct SwapBanner: View {
    let replaced: ImpactTracker.PutBack
    let product: Product
    let result: ScoreResult
    @Environment(ImpactTracker.self) private var impact
    @State private var sparkle = false
    @State private var firstSwap = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.triangle.swap")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Theme.good, in: Circle())
                .symbolEffect(.bounce, value: sparkle)
            VStack(alignment: .leading, spacing: 1) {
                Text("Nice swap!").font(.subheadline.weight(.bold))
                Text(firstSwap ? "Inspire a friend to do the same" : "Instead of \(replaced.name)")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            ShareButton(card: { .swap(replaced, product, result) }) {
                Label("Share", systemImage: "square.and.arrow.up")
                    .symbolEffect(.bounce, options: .repeat(firstSwap ? 3 : 1), value: sparkle)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
            .tint(Theme.good)
            .shadow(color: Theme.good.opacity(firstSwap ? 0.5 : 0), radius: 8)
            .accessibilityLabel("Share my swap")
        }
        .padding(10)
        .background(Theme.good.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .contain)
        .onAppear {
            firstSwap = impact.takeFirstSwapNudge()
            sparkle = true
        }
        .sensoryFeedback(.success, trigger: sparkle)
    }
}

struct ProductResultView: View {
    let product: Product
    let result: ScoreResult
    /// Off for products the user added themselves: they have no category to search.
    var showsAlternatives = true

    @State private var showIngredients = false

    var body: some View {
        ScrollViewReader { proxy in
            list
                .task {
                    guard let target = Screenshot.scrollTarget else { return }
                    try? await Task.sleep(for: .milliseconds(600))
                    proxy.scrollTo(target, anchor: UnitPoint(x: 0.5, y: 0.09))
                }
        }
    }

    private var list: some View {
        List {
            Section { header }

            Section {
                ShareReasonRow(kind: result.verdict == .good ? .recommend : .warn) { .product(product, result) }
            }

            if result.verdict != .good, showsAlternatives {
                AlternativesSection(product: product, result: result)
            }

            if !result.isReliable || !result.dataNotes.isEmpty {
                Section {
                    ForEach(result.dataNotes, id: \.self) { note in
                        Label(note, systemImage: "info.circle")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if !result.concerns.isEmpty {
                Section("What to know") {
                    if let cap = result.capReason {
                        FindingRow(finding: Finding(title: "Score capped at \(result.score)", detail: cap, kind: .concern(.high)))
                    }
                    ForEach(result.concerns) { FindingRow(finding: $0) }
                }
                .id("concerns")
            }

            if !result.positives.isEmpty {
                Section("The good part") {
                    ForEach(result.positives) { FindingRow(finding: $0) }
                }
            }

            Section {
                ForEach(result.components) { ComponentRow(component: $0) }
            } header: {
                Text("How the score is made")
            } footer: {
                Text("Missing parts are left out and the rest re-weighted.")
            }
            .id("breakdown")

            nutritionSection

            if let ingredients = product.ingredientsText {
                Section("Ingredients") {
                    Text(ingredients)
                        .font(.subheadline)
                        .lineLimit(showIngredients ? nil : 4)
                    if ingredients.count > 160 {
                        Button(showIngredients ? "Show less" : "Show all") { showIngredients.toggle() }
                            .font(.subheadline)
                    }
                }
            }

            Section {
                EmptyView()
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Product data from [Open Food Facts](https://world.openfoodfacts.org/product/\(product.barcode)), available under the Open Database License. Recipes change, so always check the label on the pack.")
                    Text("Scores are general information, not medical or dietary advice. If you have an allergy, always read the physical label.")
                }
                .font(.footnote)
            }
        }
        .listStyle(.insetGrouped)
    }

    private var header: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                AsyncImage(url: product.imageURL) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Image(systemName: "photo").font(.title2).foregroundStyle(.tertiary)
                }
                .frame(width: 72, height: 72)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(product.name).font(.headline)
                    Text([product.brand, product.quantity].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(product.barcode).font(.caption.monospacedDigit()).foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 20) {
                ScoreRing(score: result.score, verdict: result.verdict)
                VStack(alignment: .leading, spacing: 6) {
                    Text(result.isReliable ? result.verdict.title : "\(result.verdict.title)?")
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        .foregroundStyle(result.verdict.color)
                    Text(result.isReliable ? result.verdict.tagline : "Not enough label data to be sure.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var nutritionSection: some View {
        let readings = NutrientLevels.readings(for: product.nutrients, isBeverage: product.isBeverage)
        if !readings.isEmpty {
            Section {
                ForEach(readings, id: \.nutrient) { NutrientRow(reading: $0) }
            } header: {
                Text(product.isBeverage ? "Nutrition per 100 ml" : "Nutrition per 100 g")
            } footer: {
                Text("Colours follow the UK Food Standards Agency traffic lights; fibre and protein use EU claim levels. Bars show the share of an adult's daily reference intake.")
            }
            .id("nutrition")
        }
    }
}

struct NutrientRow: View {
    let reading: NutrientLevels.Reading

    private var color: Color { reading.level?.tone.color ?? Color(.systemGray3) }
    private var valueText: String {
        let digits = reading.nutrient == .energy ? 0...0 : 0...1
        return "\(reading.value.formatted(.number.precision(.fractionLength(digits)))) \(reading.nutrient.unit)"
    }
    private var percentText: String { "\(Int((reading.shareOfReferenceIntake * 100).rounded()))%" }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(reading.nutrient.name).font(.subheadline)
                if let level = reading.level {
                    Text(level.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(level.tone == .neutral ? Color.secondary : color)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(color.opacity(0.14), in: Capsule())
                }
                Spacer()
                Text(valueText).font(.subheadline.monospacedDigit().weight(.semibold))
            }
            HStack(spacing: 10) {
                MeterBar(fraction: reading.shareOfReferenceIntake, color: color, height: 10)
                Text(percentText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .trailing)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(reading.nutrient.name), \(valueText), \(reading.level?.title ?? ""), \(percentText) of daily intake")
    }
}

struct FindingRow: View {
    let finding: Finding

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(finding.title).font(.subheadline.weight(.semibold))
                Text(finding.detail).font(.subheadline).foregroundStyle(.secondary)
                if let risk = finding.risk {
                    Text(risk.title).font(.caption.weight(.medium)).foregroundStyle(risk.color)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var icon: some View {
        switch finding.kind {
        case .positive:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.good)
        case .concern(let risk):
            Image(systemName: risk >= .moderate ? "exclamationmark.circle.fill" : "circle.fill")
                .foregroundStyle(risk.color)
                .imageScale(risk >= .moderate ? .medium : .small)
        }
    }
}

struct ComponentRow: View {
    let component: ScoreComponent

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(component.name).font(.subheadline)
                Text("\(Int(component.weight * 100))%").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(component.value.map { "\(Int($0.rounded()))" } ?? "No data")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(component.value == nil ? .secondary : .primary)
            }
            if let value = component.value {
                MeterBar(fraction: value / 100, color: Verdict(score: Int(value)).barColor, height: 14)
            }
        }
        .padding(.vertical, 2)
    }
}
