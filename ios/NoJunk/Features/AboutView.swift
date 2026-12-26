import SwiftUI

/// About ZeroJunk: how scores work, sources, privacy and support links.
/// Apple requires the privacy policy to be reachable inside the app.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(Theme.brand, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ZeroJunk").font(.headline)
                            Text("Version \(version)").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    AboutRow(title: "Good, Bad or Ugly", detail: "Each product gets a score out of 100: 70–100 Good, 40–69 Bad, 0–39 Ugly.")
                    AboutRow(title: "What goes into it", detail: "Nutrition 50%, ingredients and additives 30%, processing 10%, and a clean bonus 10% for organic or short ingredient lists. A high-risk additive caps the score at 39.")
                    AboutRow(title: "Nutrition bars", detail: "Sugars, saturated fat and salt use the UK Food Standards Agency traffic lights. Fibre and protein use EU nutrition claim levels. Bars show the share of an adult's daily reference intake.")
                    AboutRow(title: "Sources", detail: "Nutrition points follow the Nutri-Score method. Additive risk levels draw on EFSA, IARC and US FDA assessments. Processing levels use the NOVA classification.")
                } header: {
                    Text("How scores work")
                }

                Section {
                    Link(destination: URL(string: "https://world.openfoodfacts.org")!) {
                        AboutRow(title: "Open Food Facts", detail: "Product data comes from Open Food Facts, available under the Open Database License. Recipes change, so check the pack.")
                    }
                } header: {
                    Text("Product data")
                }

                LifetimeSection()

                DataSharingSection()

                Section {
                    LinkRow(title: "Privacy policy", systemImage: "hand.raised", url: "https://www.zerojunk.co/privacy")
                    LinkRow(title: "Terms of use", systemImage: "doc.text", url: "https://www.zerojunk.co/terms")
                    LinkRow(title: "Contact & support", systemImage: "envelope", url: "https://www.zerojunk.co/contact")
                    LinkRow(title: "Website", systemImage: "globe", url: "https://www.zerojunk.co")
                } footer: {
                    Text("ZeroJunk has no account and no ads. Your cart history stays on this iPhone; scan stats are shared only if you turn on Share stats. Scores are general information, not medical or dietary advice. If you have an allergy or a health condition, always read the label and follow your doctor's advice.")
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

private struct AboutRow: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary)
            Text(detail).font(.subheadline).foregroundStyle(Color.secondary)
        }
        .padding(.vertical, 2)
    }
}

private struct LinkRow: View {
    let title: String
    let systemImage: String
    let url: String

    var body: some View {
        Link(destination: URL(string: url)!) {
            HStack {
                Label(title, systemImage: systemImage).foregroundStyle(Color.primary)
                Spacer()
                Image(systemName: "arrow.up.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
            }
        }
    }
}

/// Toolbar button that opens About.
struct AboutButton: View {
    @State private var showAbout = false

    var body: some View {
        Button("About ZeroJunk", systemImage: "info.circle") { showAbout = true }
            .sheet(isPresented: $showAbout) { AboutView() }
    }
}
