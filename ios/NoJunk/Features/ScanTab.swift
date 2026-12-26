import AVFoundation
import SwiftUI
import VisionKit

struct ScanTab: View {
    @Environment(AppRouter.self) private var router
    @State private var showManualEntry = false
    @State private var cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Environment(\.scenePhase) private var scenePhase

    private var scannerSupported: Bool { DataScannerViewController.isSupported }
    private var canScan: Bool { scannerSupported && cameraStatus == .authorized }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.scanPath) {
            Group {
                if canScan {
                    scanner
                } else {
                    ManualLookupView(reason: unavailableReason, onLookup: open)
                }
            }
            .navigationTitle("Scan")
            .navigationBarTitleDisplayMode(canScan ? .inline : .large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { AboutButton() }
                if canScan {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Type a barcode", systemImage: "keyboard") { showManualEntry = true }
                    }
                }
            }
            .navigationDestination(for: String.self) { ProductScreen(barcode: $0) }
            .sheet(isPresented: $showManualEntry) {
                NavigationStack {
                    ManualLookupView(reason: nil) { code in
                        showManualEntry = false
                        open(code)
                    }
                    .navigationTitle("Look up a product")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { Button("Cancel") { showManualEntry = false } }
                }
            }
        }
        .task {
            if let code = Screenshot.barcode, router.scanPath.isEmpty { router.scanPath = [code] }
            await requestCameraIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { cameraStatus = AVCaptureDevice.authorizationStatus(for: .video) }
        }
    }

    private var scanner: some View {
        ZStack(alignment: .bottom) {
            BarcodeScannerView(isActive: router.scanPath.isEmpty && router.tab == .scan && !showManualEntry, onBarcode: open)
                .ignoresSafeArea(edges: .horizontal)
            Text("Point your camera at a barcode")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.regularMaterial, in: Capsule())
                .padding(.bottom, 28)
        }
    }

    private var unavailableReason: String? {
        if !scannerSupported { return "The camera scanner isn't available on this device. Type a barcode or try a sample product." }
        switch cameraStatus {
        case .denied, .restricted: return "Camera access is off. Allow it in Settings to scan, or type a barcode below."
        case .notDetermined: return nil
        default: return nil
        }
    }

    private func open(_ raw: String) {
        let code = Barcode.normalize(raw)
        guard Barcode.isValid(code), router.scanPath.isEmpty else { return }
        router.scanPath.append(code)
    }

    private func requestCameraIfNeeded() async {
        guard scannerSupported, cameraStatus == .notDetermined else { return }
        _ = await AVCaptureDevice.requestAccess(for: .video)
        cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    }
}

/// Live barcode scanner using VisionKit. Reads EAN-13, EAN-8, UPC-E and UPC-A (reported as EAN-13).
struct BarcodeScannerView: UIViewControllerRepresentable {
    var isActive: Bool
    var onBarcode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {
        context.coordinator.onBarcode = onBarcode
        if isActive, !controller.isScanning {
            try? controller.startScanning()
        } else if !isActive, controller.isScanning {
            controller.stopScanning()
        }
    }

    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator: Coordinator) {
        controller.stopScanning()
    }

    func makeCoordinator() -> Coordinator { Coordinator(onBarcode: onBarcode) }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onBarcode: (String) -> Void

        init(onBarcode: @escaping (String) -> Void) { self.onBarcode = onBarcode }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onBarcode(value)
                    return
                }
            }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            if case .barcode(let barcode) = item, let value = barcode.payloadStringValue { onBarcode(value) }
        }
    }
}

struct SampleProduct: Identifiable, Hashable {
    var id: String { barcode }
    let barcode: String
    let name: String
}

/// Typing a barcode, and sample products for testing (the Simulator has no camera).
struct ManualLookupView: View {
    var reason: String?
    var onLookup: (String) -> Void

    @State private var code = ""
    @FocusState private var focused: Bool

    static let samples: [SampleProduct] = [
        .init(barcode: "0030000010204", name: "Quaker Old Fashioned Oats"),
        .init(barcode: "3329770077003", name: "Yoplait Skyr Nature 0%"),
        .init(barcode: "0014113910330", name: "Wonderful Pistachios, Lightly Salted"),
        .init(barcode: "0016000275287", name: "Cheerios"),
        .init(barcode: "0028400090858", name: "Lay's Classic Potato Chips"),
        .init(barcode: "0041570054161", name: "Almond Breeze Unsweetened Vanilla"),
        .init(barcode: "3017620422003", name: "Nutella"),
        .init(barcode: "5449000000996", name: "Coca-Cola Original"),
        .init(barcode: "0038000222634", name: "Pop-Tarts Frosted Brown Sugar Cinnamon"),
        .init(barcode: "5000159407236", name: "Mars bar"),
    ]

    private var normalized: String { Barcode.normalize(code) }

    var body: some View {
        Form {
            if let reason {
                Section {
                    Label(reason, systemImage: "camera.badge.ellipsis")
                        .foregroundStyle(.secondary)
                        .listRowBackground(Theme.brandSoft)
                    if reason.contains("Settings"), let url = URL(string: UIApplication.openSettingsURLString) {
                        Link("Open Settings", destination: url)
                    }
                }
            }
            Section {
                TextField("e.g. 3017620422003", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.none)
                    .focused($focused)
                    .font(.body.monospacedDigit())
                Button("Look up") { submit() }
                    .disabled(!Barcode.isValid(normalized))
            } header: {
                Text("Barcode number")
            } footer: {
                Text("The 8 or 13 digits under the barcode.")
            }
            Section("Try a sample product") {
                ForEach(Self.samples) { sample in
                    Button {
                        onLookup(sample.barcode)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sample.name).foregroundStyle(Color.primary)
                                Text(sample.barcode).font(.caption.monospacedDigit()).foregroundStyle(Color.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
    }

    private func submit() {
        guard Barcode.isValid(normalized) else { return }
        focused = false
        onLookup(normalized)
        code = ""
    }
}
