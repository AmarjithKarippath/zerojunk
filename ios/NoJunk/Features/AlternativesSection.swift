import SwiftUI

/// "Try instead": Good products from the same category, shown under a Bad or Ugly result.
/// Tapping one opens its full result, where the user can tap Bought (and get the swap).
struct AlternativesSection: View {
    let product: Product
    let result: ScoreResult

    @State private var state: LoadState = .loading

    enum LoadState: Equatable {
        case loading
        case loaded([Alternative])
        case failed
    }

    @State private var attempt = 0

    var body: some View {
        Section {
            switch state {
            case .loading:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Finding better options…").font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            case .failed:
                HStack {
                    Label("Couldn't load suggestions.", systemImage: "wifi.exclamationmark")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Button("Try again") {
                        state = .loading
                        attempt += 1
                    }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.borderless)
                }
            case .loaded(let alternatives) where alternatives.isEmpty:
                Label("No better match in this category yet. We're adding more products every day.", systemImage: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            case .loaded(let alternatives):
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(Array(alternatives.enumerated()), id: \.element.id) { index, alt in
                            NavigationLink(value: alt.product.barcode) {
                                AlternativeCard(alternative: alt, gain: alt.result.score - result.score, index: index)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            }
        } header: {
            Label("Try instead", systemImage: "arrow.triangle.swap")
        } footer: {
            if case .loaded(let alternatives) = state, !alternatives.isEmpty {
                Text("Good products from the same category, scored by ZeroJunk. Tap one to see why.")
            }
        }
        .task(id: "\(product.barcode)-\(attempt)") {
            let found = await AlternativesFinder.shared.alternatives(to: product, score: result.score)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { state = found.map { .loaded($0) } ?? .failed }
        }
    }
}

private struct AlternativeCard: View {
    let alternative: Alternative
    let gain: Int
    let index: Int

    @State private var shown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: alternative.product.imageURL) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Image(systemName: "photo").font(.title2).foregroundStyle(.tertiary)
                }
                .frame(width: 140, height: 100)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("\(alternative.result.score)")
                    .font(.caption.weight(.heavy).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Theme.good, in: Capsule())
                    .padding(6)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(alternative.product.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2, reservesSpace: true)
                Text(alternative.product.brand ?? " ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Label("+\(gain) points", systemImage: "arrow.up")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.good)
        }
        .frame(width: 140)
        .contentShape(Rectangle())
        .opacity(shown ? 1 : 0)
        .offset(x: shown ? 0 : 24)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(Double(index) * 0.07)) { shown = true }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(alternative.product.name), \(alternative.product.brand ?? ""), scores \(alternative.result.score), Good")
        .accessibilityHint("Opens this product")
    }
}
