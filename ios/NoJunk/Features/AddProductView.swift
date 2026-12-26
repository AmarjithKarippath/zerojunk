import PhotosUI
import SwiftUI

/// Add a product Open Food Facts doesn't have: photograph the label, check what was read,
/// and see the score straight away. Photos stay on the iPhone; only the text is shared.
struct AddProductView: View {
    let barcode: String
    var onSaved: () -> Void

    @Environment(UserProductStore.self) private var store
    @Environment(ImpactTracker.self) private var impact
    @Environment(\.dismiss) private var dismiss

    enum Slot: String, Identifiable, CaseIterable {
        case front, ingredients, nutrition
        var id: String { rawValue }

        var title: String {
            switch self {
            case .front: "Front of pack"
            case .ingredients: "Ingredients"
            case .nutrition: "Nutrition table"
            }
        }

        var hint: String {
            switch self {
            case .front: "Optional. Helps you recognise it later."
            case .ingredients: "We'll read the ingredient list for you."
            case .nutrition: "We'll read the per 100 g values."
            }
        }

        var icon: String {
            switch self {
            case .front: "shippingbox"
            case .ingredients: "list.bullet.rectangle"
            case .nutrition: "chart.bar.doc.horizontal"
            }
        }
    }

    @State private var photos: [Slot: UIImage] = [:]
    @State private var reading: Set<Slot> = []
    @State private var cameraSlot: Slot?
    @State private var pickerItem: PhotosPickerItem?
    @State private var pickerSlot: Slot = .front
    @State private var showPicker = false

    @State private var name = ""
    @State private var brand = ""
    @State private var quantity = ""
    @State private var ingredients = ""
    @State private var isDrink = false
    @State private var energy = ""
    @State private var sugars = ""
    @State private var saturatedFat = ""
    @State private var salt = ""
    @State private var fibre = ""
    @State private var protein = ""

    private var cameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var body: some View {
        NavigationStack {
            Form {
                if let preview { previewSection(preview) }

                Section {
                    ForEach(Slot.allCases) { photoRow($0) }
                } header: {
                    Text("Label photos")
                } footer: {
                    Text("Text is read on your iPhone. Photos are never uploaded.")
                }

                Section("Product") {
                    TextField("Name, e.g. Chocolate Digestives", text: $name)
                    TextField("Brand", text: $brand)
                    TextField("Pack size, e.g. 300 g", text: $quantity)
                    Toggle("It's a drink", isOn: $isDrink)
                }

                Section {
                    TextField("Ingredients as printed on the pack", text: $ingredients, axis: .vertical)
                        .lineLimit(4...12)
                } header: {
                    Text("Ingredients")
                } footer: {
                    Text("Check what we read against the pack. The order matters for the score.")
                }

                Section {
                    nutrientField(isDrink ? "Energy (kcal per 100 ml)" : "Energy (kcal per 100 g)", text: $energy)
                    nutrientField("Sugars (g)", text: $sugars)
                    nutrientField("Saturated fat (g)", text: $saturatedFat)
                    nutrientField("Salt (g)", text: $salt)
                    nutrientField("Fibre (g)", text: $fibre)
                    nutrientField("Protein (g)", text: $protein)
                } header: {
                    Text(isDrink ? "Nutrition per 100 ml" : "Nutrition per 100 g")
                } footer: {
                    Text("Use the per 100 g (or 100 ml) column, not per serving.")
                }

                Section {
                    EmptyView()
                } footer: {
                    Text("When you save, the product details you typed or we read (not the photos) are sent to ZeroJunk so we can add the product for everyone. Barcode \(barcode).")
                }
            }
            .navigationTitle("Add this product")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .sheet(item: $cameraSlot) { slot in
                CameraPicker { image in Task { await use(image, for: slot) } }
                    .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showPicker, selection: $pickerItem, matching: .images)
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                let slot = pickerSlot
                pickerItem = nil
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                        await use(image, for: slot)
                    }
                }
            }
        }
    }

    // MARK: Pieces

    private func photoRow(_ slot: Slot) -> some View {
        HStack(spacing: 12) {
            ZStack {
                if let image = photos[slot] {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: slot.icon).font(.title3).foregroundStyle(Theme.brand)
                }
                if reading.contains(slot) {
                    Color.black.opacity(0.35)
                    ProgressView().tint(.white)
                }
            }
            .frame(width: 52, height: 52)
            .background(Theme.brandSoft, in: RoundedRectangle(cornerRadius: 10))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(slot.title).font(.subheadline.weight(.semibold))
                Text(reading.contains(slot) ? "Reading the label…" : photos[slot] == nil ? slot.hint : "Done. Check the fields below.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)

            if cameraAvailable {
                Button { cameraSlot = slot } label: { Image(systemName: "camera").font(.body.weight(.semibold)) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Take a photo of the \(slot.title.lowercased())")
            }
            Button {
                pickerSlot = slot
                showPicker = true
            } label: {
                Image(systemName: "photo.on.rectangle").font(.body.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Choose a photo of the \(slot.title.lowercased())")
        }
        .animation(.easeInOut(duration: 0.2), value: reading)
    }

    private func nutrientField(_ title: String, text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField("–", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 90)
        }
    }

    private func previewSection(_ preview: ScoreResult) -> some View {
        Section {
            HStack(spacing: 16) {
                ScoreRing(score: preview.score, verdict: preview.verdict, size: 72, lineWidth: 8)
                VStack(alignment: .leading, spacing: 4) {
                    Text(preview.isReliable ? preview.verdict.title : "\(preview.verdict.title)?")
                        .font(.system(.title, design: .rounded, weight: .heavy))
                        .foregroundStyle(preview.verdict.color)
                        .contentTransition(.numericText())
                    Text(preview.isReliable ? "Live score from what you've entered." : "Add the ingredients and nutrition for a reliable score.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: preview.score)
        }
    }

    // MARK: Logic

    private var draft: UserProduct {
        UserProduct(
            barcode: barcode,
            name: name.trimmingCharacters(in: .whitespaces),
            brand: brand.trimmingCharacters(in: .whitespaces),
            quantity: quantity.trimmingCharacters(in: .whitespaces),
            ingredientsText: ingredients.trimmingCharacters(in: .whitespacesAndNewlines),
            nutrients: Nutrients(
                energyKcal: Self.number(energy),
                sugars: Self.number(sugars),
                saturatedFat: Self.number(saturatedFat),
                salt: Self.number(salt),
                fiber: Self.number(fibre),
                protein: Self.number(protein)
            ),
            isDrink: isDrink,
            addedAt: .now
        )
    }

    private var hasData: Bool {
        !ingredients.trimmingCharacters(in: .whitespaces).isEmpty || [energy, sugars, saturatedFat, salt].contains { Self.number($0) != nil }
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && hasData && reading.isEmpty
    }

    private var preview: ScoreResult? {
        hasData ? NoJunkScorer.score(draft.product(imageURL: nil)) : nil
    }

    private func use(_ image: UIImage, for slot: Slot) async {
        withAnimation { photos[slot] = image }
        guard slot != .front else { return }
        reading.insert(slot)
        defer { reading.remove(slot) }
        guard let rows = try? await LabelReader.rows(in: image) else { return }
        withAnimation {
            switch slot {
            case .ingredients:
                let text = LabelParser.ingredients(from: rows)
                if !text.isEmpty { ingredients = text }
            case .nutrition:
                let n = LabelParser.nutrients(from: rows)
                let kcal = n.energyKcal ?? n.energyKJ.map { ($0 / 4.184).rounded() }
                fill(&energy, kcal)
                fill(&sugars, n.sugars)
                fill(&saturatedFat, n.saturatedFat)
                fill(&salt, n.salt)
                fill(&fibre, n.fiber)
                fill(&protein, n.protein)
            case .front:
                break
            }
        }
    }

    private func fill(_ field: inout String, _ value: Double?) {
        guard let value else { return }
        field = value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }

    private func save() {
        let product = draft
        let photo = photos[.front].flatMap { Self.jpeg($0) }
        store.save(product, frontPhoto: photo)
        let result = NoJunkScorer.score(product.product(imageURL: nil))
        Task { await impact.submitProduct(product, result: result) }
        onSaved()
        dismiss()
    }

    static func number(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        return cleaned.isEmpty ? nil : Double(cleaned)
    }

    /// A small JPEG of the front photo for the result screen and History.
    static func jpeg(_ image: UIImage) -> Data? {
        let maxSide: CGFloat = 600
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        return resized.jpegData(compressionQuality: 0.75)
    }
}
