import SwiftUI

/// Everything the user added to their cart, with a monthly Good / Bad / Ugly doughnut on top.
struct HistoryTab: View {
    @Environment(CartStore.self) private var cart
    @Environment(AppRouter.self) private var router
    @Environment(ImpactTracker.self) private var impact
    @Environment(PurchaseStore.self) private var purchases
    @State private var confirmClear = false
    @State private var showLifetime = false

    private struct Month: Identifiable {
        let start: Date
        let entries: [CartEntry]
        var id: Date { start }
    }

    /// Free History shows the newest 20; older entries stay saved and come back with Lifetime.
    private var access: (visible: [CartEntry], locked: Int) {
        HistoryAccess.split(cart.entries, unlocked: purchases.hasLifetime)
    }

    private var months: [Month] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: access.visible) { calendar.dateInterval(of: .month, for: $0.addedAt)!.start }
        return groups.map { Month(start: $0.key, entries: $0.value) }.sorted { $0.start > $1.start }
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.historyPath) {
            Group {
                if cart.entries.isEmpty {
                    ContentUnavailableView {
                        Label("Your cart is empty", systemImage: "cart")
                    } description: {
                        Text("Scan a product and tap Bought. Everything you buy shows up here, with a monthly Good, Bad and Ugly breakdown.")
                    } actions: {
                        Button("Scan a product", systemImage: "barcode.viewfinder") { router.scanAnother() }
                            .buttonStyle(.borderedProminent)
                    }
                    .transition(.opacity)
                } else {
                    List {
                        Section {
                            CartDashboard(summary: cart.summary())
                            ShareReasonRow(kind: .month) {
                                .month(impact.monthStats(cart.summary()))
                            }
                        } footer: {
                            // A heads-up as free History gets close to its limit.
                            if !purchases.hasLifetime, access.locked == 0, cart.entries.count >= HistoryAccess.freeLimit - 5 {
                                Button {
                                    showLifetime = true
                                } label: {
                                    Text("Free History keeps your newest \(HistoryAccess.freeLimit) products. ") + Text("Unlock all of it").foregroundStyle(Theme.brand).bold()
                                }
                                .buttonStyle(.plain)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            }
                        }
                        ForEach(months) { month in
                            Section(month.start.formatted(.dateTime.month(.wide).year())) {
                                ForEach(month.entries) { entry in
                                    NavigationLink(value: entry.barcode) { CartRow(entry: entry) }
                                }
                                .onDelete { offsets in
                                    let ids = Set(offsets.map { month.entries[$0].id })
                                    withAnimation(.snappy) { cart.delete(ids: ids) }
                                }
                            }
                        }
                        if access.locked > 0 {
                            Section { LockedHistoryRow(count: access.locked) }
                        }
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: cart.entries.isEmpty)
            .navigationTitle("History")
            .navigationDestination(for: String.self) { ProductScreen(barcode: $0, showsActions: false) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { AboutButton() }
                if !cart.entries.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear", role: .destructive) { confirmClear = true }
                    }
                }
            }
            .sheet(isPresented: $showLifetime) { LifetimeView() }
            .confirmationDialog("Clear your whole cart history?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear history", role: .destructive) { withAnimation { cart.clear() } }
            } message: {
                Text("This removes every product and resets the monthly chart. It can't be undone.")
            }
        }
    }
}

private struct CartRow: View {
    let entry: CartEntry

    var body: some View {
        HStack(spacing: 14) {
            ScoreBadge(score: entry.score, verdict: entry.verdict)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name).font(.body.weight(.medium)).lineLimit(2)
                Text([entry.brand, entry.addedAt.formatted(.relative(presentation: .named))]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Dashboard

/// Doughnut of this month's Good / Bad / Ugly products, with the change from last month.
struct CartDashboard: View {
    let summary: MonthlySummary

    /// 0 → 1: drives the doughnut sweep, the rolling counts and the row entrance.
    @State private var progress: Double = 0
    @State private var rowsShown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("This month").font(.title3.weight(.bold))
                Spacer()
                Text(summary.month.formatted(.dateTime.month(.wide).year()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 20) {
                doughnut
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(Verdict.allCases.enumerated()), id: \.element) { index, verdict in
                        VerdictStatRow(verdict: verdict, summary: summary, progress: progress)
                            .opacity(rowsShown ? 1 : 0)
                            .offset(x: rowsShown ? 0 : 24)
                            .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.15 + Double(index) * 0.08),
                                       value: rowsShown)
                    }
                }
            }

            Text(summary.headline)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(rowsShown ? 1 : 0)
                .animation(.easeOut(duration: 0.4).delay(0.45), value: rowsShown)
        }
        .padding(.vertical, 8)
        .onAppear {
            rowsShown = true
            progress = 1
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.85), value: summary)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var doughnut: some View {
        ZStack {
            DoughnutRing(summary: summary, progress: progress)
                .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 1.1).delay(0.1), value: progress)
            VStack(spacing: 0) {
                // Rolls 0 → total: the text changes once, and numericText animates the digits.
                Text("\(progress > 0 ? summary.total : 0)")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .contentTransition(.numericText(value: Double(progress > 0 ? summary.total : 0)))
                    .animation(.spring(response: 0.7, dampingFraction: 0.9).delay(0.25), value: progress)
                Text(summary.total == 1 ? "product" : "products")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 140, height: 140)
    }

    private var accessibilityText: String {
        let parts = Verdict.allCases.map { "\(summary.count($0)) \($0.title)" }.joined(separator: ", ")
        return "This month: \(summary.total) products. \(parts). \(summary.headline)"
    }
}

private struct VerdictStatRow: View {
    let verdict: Verdict
    let summary: MonthlySummary
    let progress: Double

    private var count: Int { summary.count(verdict) }
    private var change: Int { summary.change(verdict) }
    /// More Good is better; more Bad or Ugly is worse.
    private var isImprovement: Bool { verdict == .good ? change > 0 : change < 0 }

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(verdict.color).frame(width: 10, height: 10)
            Text(verdict.title).font(.subheadline.weight(.semibold))
            Spacer(minLength: 4)
            Text("\(progress > 0 ? count : 0)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .contentTransition(.numericText(value: Double(progress > 0 ? count : 0)))
                .animation(.spring(response: 0.6, dampingFraction: 0.9).delay(0.35), value: progress)
            changeChip
        }
    }

    @ViewBuilder private var changeChip: some View {
        Group {
            if !summary.hasLastMonth {
                Text("new").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            } else if change == 0 {
                Label("0", systemImage: "equal")
                    .foregroundStyle(.secondary)
            } else {
                Label("\(abs(change))", systemImage: change > 0 ? "arrow.up" : "arrow.down")
                    .foregroundStyle(isImprovement ? Theme.good : Theme.barRed)
                    .symbolEffect(.bounce, value: progress == 1)
            }
        }
        .font(.caption.weight(.bold))
        .labelStyle(ChipLabelStyle())
        .frame(minWidth: 44, alignment: .trailing)
        .accessibilityLabel(chipAccessibility)
    }

    private var chipAccessibility: String {
        guard summary.hasLastMonth else { return "new this month" }
        if change == 0 { return "same as last month" }
        return "\(change > 0 ? "up" : "down") \(abs(change)) from last month"
    }
}

private struct ChipLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 2) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

/// The doughnut: one ring segment per verdict, drawn with `trim`, which SwiftUI animates
/// natively. As `progress` goes 0 → 1 the segments sweep round clockwise from 12 o'clock.
private struct DoughnutRing: View {
    let summary: MonthlySummary
    var progress: Double

    private let lineWidth: CGFloat = 22
    /// Gap between segments, as a fraction of the full circle.
    private let gap = 0.012

    private struct Segment: Identifiable {
        let verdict: Verdict
        let from: Double
        let to: Double
        var id: Verdict { verdict }
    }

    private var segments: [Segment] {
        let total = Double(summary.total)
        guard total > 0 else { return [] }
        let present = Verdict.allCases.filter { summary.count($0) > 0 }
        var start = 0.0
        return present.map { v in
            let end = start + Double(summary.count(v)) / total
            let trimmedEnd = present.count > 1 ? max(start, end - gap) : end
            defer { start = end }
            return Segment(verdict: v, from: start, to: trimmedEnd)
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemGray5), lineWidth: lineWidth)
            ForEach(segments) { segment in
                Circle()
                    .trim(from: segment.from * progress, to: segment.to * progress)
                    .stroke(segment.verdict.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(lineWidth / 2)
        .scaleEffect(0.9 + 0.1 * progress)
        .accessibilityHidden(true)
    }
}
