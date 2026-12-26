import StoreKit
import SwiftUI

/// The ZeroJunk Lifetime screen: one payment, unlimited History, no subscription.
struct LifetimeView: View {
    /// How many older products are waiting behind the lock, to make the value concrete.
    var lockedCount = 0

    @Environment(PurchaseStore.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    if purchases.hasLifetime {
                        unlocked
                    } else {
                        benefits
                        buyArea
                    }
                    legal
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .background(
                LinearGradient(colors: [Theme.brandSoft, Color(.systemBackground)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.45))
                    .ignoresSafeArea()
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .task { if purchases.lifetime == nil { await purchases.loadProduct() } }
            .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.75).delay(0.1)) { appeared = true } }
            .sensoryFeedback(.success, trigger: purchases.hasLifetime)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: purchases.hasLifetime)
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: purchases.hasLifetime ? "checkmark.seal.fill" : "infinity")
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(Theme.brand, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: Theme.brand.opacity(0.35), radius: 14, y: 6)
                .scaleEffect(appeared ? 1 : 0.6)
                .opacity(appeared ? 1 : 0)
                .contentTransition(.symbolEffect(.replace))
            Text("ZeroJunk Lifetime")
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
            Text(purchases.hasLifetime ? "Unlocked. Thank you for supporting ZeroJunk!" : "One payment. Unlimited History, for good.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 18) {
            Benefit(icon: "clock.arrow.circlepath", color: Theme.brand,
                    title: "Unlimited History",
                    detail: lockedCount > 0
                        ? "Every product you've bought, not just the newest \(HistoryAccess.freeLimit). Your \(lockedCount) older \(lockedCount == 1 ? "product comes" : "products come") straight back."
                        : "Every product you buy, not just the newest \(HistoryAccess.freeLimit).")
            Benefit(icon: "chart.pie.fill", color: Theme.good,
                    title: "See how your basket changes",
                    detail: "Look back month by month at your Good, Bad and Ugly mix.")
            Benefit(icon: "creditcard", color: Theme.bad,
                    title: "No subscription",
                    detail: "Pay once and it's yours. Restore it on a new iPhone with the same Apple Account.")
            Benefit(icon: "heart.fill", color: Theme.ugly,
                    title: "Keep ZeroJunk independent",
                    detail: "No ads, no tracking and no food brand money. You keep the scores honest.")
        }
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
        .offset(y: appeared ? 0 : 30)
        .opacity(appeared ? 1 : 0)
    }

    @ViewBuilder private var buyArea: some View {
        VStack(spacing: 12) {
            Button {
                Task { await purchases.buy() }
            } label: {
                Group {
                    if purchases.state == .purchasing {
                        ProgressView().tint(.white)
                    } else if let product = purchases.lifetime {
                        Text("Unlock for \(product.displayPrice)")
                    } else {
                        Text(purchases.loadFailed ? "App Store unavailable" : "Loading price…")
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 30)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(purchases.lifetime == nil || purchases.state == .purchasing)

            Text("One-time payment. No subscription.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            switch purchases.state {
            case .pending:
                Label("Waiting for approval. History unlocks as soon as it's approved.", systemImage: "hourglass")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Theme.ugly)
            default:
                EmptyView()
            }

            if purchases.loadFailed, purchases.lifetime == nil {
                Button("Try again") { Task { await purchases.loadProduct() } }
                    .font(.subheadline)
            }

            Button("Restore purchases") { Task { await purchases.restore() } }
                .font(.subheadline)
                .disabled(purchases.state == .purchasing)
        }
        .multilineTextAlignment(.center)
    }

    private var unlocked: some View {
        VStack(spacing: 16) {
            Label("Your History is unlimited on this Apple Account.", systemImage: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(Theme.good)
                .multilineTextAlignment(.center)
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .transition(.scale.combined(with: .opacity))
    }

    private var legal: some View {
        HStack(spacing: 16) {
            Link("Terms of use", destination: URL(string: "https://www.zerojunk.co/terms")!)
            Link("Privacy policy", destination: URL(string: "https://www.zerojunk.co/privacy")!)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

private struct Benefit: View {
    let icon: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(color, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Shown at the end of free History when older products are hidden.
struct LockedHistoryRow: View {
    let count: Int
    @Environment(PurchaseStore.self) private var purchases
    @State private var showLifetime = false

    var body: some View {
        Button { showLifetime = true } label: {
            VStack(spacing: 10) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.brand)
                Text("\(count) older \(count == 1 ? "product" : "products")")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Free History keeps your newest \(HistoryAccess.freeLimit). Unlock all of it, for good, with one payment.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(purchases.lifetime.map { "Unlock History · \($0.displayPrice)" } ?? "Unlock History")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(Theme.brand, in: Capsule())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showLifetime) { LifetimeView(lockedCount: count) }
    }
}

/// About → ZeroJunk Lifetime.
struct LifetimeSection: View {
    @Environment(PurchaseStore.self) private var purchases
    @State private var showLifetime = false

    var body: some View {
        Section {
            if purchases.hasLifetime {
                Label("Lifetime unlocked. Thank you!", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(Theme.good)
            } else {
                Button { showLifetime = true } label: {
                    HStack {
                        Label("Unlock unlimited History", systemImage: "infinity")
                        Spacer()
                        Text(purchases.lifetime?.displayPrice ?? "").foregroundStyle(.secondary)
                    }
                }
                Button("Restore purchases") { Task { await purchases.restore() } }
                    .disabled(purchases.state == .purchasing)
            }
        } header: {
            Text("ZeroJunk Lifetime")
        } footer: {
            if !purchases.hasLifetime {
                if case .failed(let message) = purchases.state {
                    Text(message)
                } else {
                    Text("Free History keeps your newest \(HistoryAccess.freeLimit) products. One payment unlocks all of it. No subscription.")
                }
            }
        }
        .sheet(isPresented: $showLifetime) { LifetimeView() }
    }
}
