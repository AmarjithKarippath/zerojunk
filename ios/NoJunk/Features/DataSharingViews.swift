import SwiftUI

/// Asked once, right after the first Put back or Bought. Nothing leaves the phone until the user
/// taps Share stats; if they do, the action that prompted it counts too.
struct ConsentSheet: View {
    var moment: ImpactTracker.Moment? = nil

    @Environment(ImpactTracker.self) private var impact
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    private var icon: String {
        switch moment {
        case .putBack: "arrow.uturn.backward"
        case .boughtGood: "leaf.fill"
        default: "chart.bar.xaxis"
        }
    }

    private var title: String {
        switch moment {
        case .putBack: "You just left junk on the shelf"
        case .boughtGood: "Nice pick!"
        default: "Help us prove junk food can be beaten"
        }
    }

    private var subtitle: String {
        switch moment {
        case .putBack(let name):
            "Count putting back \(name) toward ZeroJunk's impact? Sharing your scan stats also helps us find better alternatives to the junk you skip."
        case .boughtGood(let name):
            "Count \(name) toward ZeroJunk's impact? Sharing your scan stats also helps us find better alternatives to the products you buy."
        default:
            "Sharing your scan stats helps us find better alternatives to the products you check, and counts toward ZeroJunk's impact."
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Image(systemName: icon)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .background(Theme.brand, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .scaleEffect(appeared ? 1 : 0.6)
                        .opacity(appeared ? 1 : 0)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(.title2.weight(.bold))
                        Text(subtitle)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        ConsentPoint(icon: "barcode", title: "What's shared",
                                     detail: "The products you scan, buy, put back and swap, with their scores, sent under a random ID. No name, no location, no contacts.")
                        ConsentPoint(icon: "leaf", title: "Why",
                                     detail: "To count how much junk ZeroJunk users leave on the shelf, and to stock healthier alternatives in our upcoming store.")
                        ConsentPoint(icon: "hand.raised", title: "Never",
                                     detail: "No ads, no tracking across other apps, never sold. Delete it all from About whenever you like.")
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
                }
                .padding(24)
                .padding(.top, 12)
            }

            VStack(spacing: 10) {
                Button {
                    impact.consent = .granted
                    dismiss()
                } label: {
                    Text("Share stats").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    impact.consent = .denied
                    dismiss()
                } label: {
                    Text("Don't share").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Text("You can change this any time in About.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
                Link("Read the privacy policy", destination: URL(string: "https://www.zerojunk.co/privacy")!)
                    .font(.footnote)
            }
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .interactiveDismissDisabled()
        .presentationDetents([.large])
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.75).delay(0.1)) { appeared = true }
        }
    }
}

private struct ConsentPoint: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.brand)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The "Your data" section in About: sharing switch, email for better picks, delete.
struct DataSharingSection: View {
    @Environment(ImpactTracker.self) private var impact
    @State private var confirmDelete = false
    @State private var working = false
    @State private var message: String?

    var body: some View {
        Section {
            Toggle(isOn: Binding(
                get: { impact.consent == .granted },
                set: { impact.consent = $0 ? .granted : .denied }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Share stats")
                    Text("Scans, buys, put backs and swaps, under a random ID")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                BetterPicksView()
            } label: {
                LabeledContent("Better picks by email") {
                    Text(impact.email ?? "Off").lineLimit(1)
                }
            }

            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                if working { ProgressView() } else { Text("Delete my data") }
            }
            .disabled(working)
        } header: {
            Text("Your data")
        } footer: {
            if let message { Text(message) }
        }
        .confirmationDialog("Delete everything ZeroJunk has from this iPhone?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete my data", role: .destructive) {
                Task {
                    working = true
                    defer { working = false }
                    do {
                        try await impact.deleteMyData()
                        message = "Done. Your shared data and email are deleted, and sharing is off. Your cart history on this iPhone is untouched."
                    } catch {
                        message = "Couldn't reach ZeroJunk. Check your connection and try again, or email hello@zerojunk.co."
                    }
                }
            }
        } message: {
            Text("This erases your shared stats and email from our servers and turns sharing off. It can't be undone.")
        }
    }
}

/// Lets the user leave an email so the ZeroJunk store can suggest healthier versions of what they buy.
struct BetterPicksView: View {
    @Environment(ImpactTracker.self) private var impact
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var offers = true
    @State private var saving = false
    @State private var error: String?

    private var isValid: Bool {
        email.wholeMatch(of: /[^\s@]+@[^\s@]+\.[^\s@]{2,}/) != nil
    }

    var body: some View {
        Form {
            Section {
                Text("Leave your email and we'll find healthier versions of the junk you still buy, as the ZeroJunk store opens.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField("you@example.com", text: $email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Toggle("Email me offers on healthier swaps", isOn: $offers)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if impact.consent != .granted {
                        Text("Turn on Share stats too, so we can see which products to find alternatives for.")
                    }
                    Text("We link your email to your shared stats. Unsubscribe or remove it any time.")
                }
            }

            if let error {
                Section { Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.ugly) }
            }

            Section {
                Button {
                    Task { await save(email) }
                } label: {
                    if saving { ProgressView().frame(maxWidth: .infinity) } else { Text("Save").frame(maxWidth: .infinity) }
                }
                .disabled(!isValid || saving)

                if impact.email != nil {
                    Button("Remove my email", role: .destructive) {
                        Task { await save(nil) }
                    }
                    .disabled(saving)
                }
            }
        }
        .navigationTitle("Better picks")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            email = impact.email ?? ""
            offers = impact.email == nil ? true : impact.marketingOK
        }
    }

    private func save(_ value: String?) async {
        saving = true
        error = nil
        defer { saving = false }
        do {
            try await impact.saveEmail(value, marketingOK: offers)
            dismiss()
        } catch {
            self.error = "Couldn't save. Check your connection and try again."
        }
    }
}
