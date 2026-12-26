import Observation

/// Which tab is showing and each tab's navigation stack, so a result screen can send the
/// user back to the scanner ("Scan another") from either tab.
@MainActor
@Observable
final class AppRouter {
    enum Tab: Hashable { case scan, history }

    var tab: Tab = Screenshot.startTab
    var scanPath: [String] = []
    var historyPath: [String] = []

    func scanAnother() {
        scanPath = []
        historyPath = []
        tab = .scan
    }
}
