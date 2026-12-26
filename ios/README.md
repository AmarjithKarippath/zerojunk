# ZeroJunk iOS prototype

SwiftUI app (iOS 17+, Swift 6) that scans a food barcode, looks the product up in Open Food Facts, and scores it **Good**, **Bad** or **Ugly** with reasons.

Open `NoJunk.xcodeproj` in Xcode and run. No packages or API keys needed.

## How it works
| Step | File |
|---|---|
| Scan the barcode (VisionKit `DataScannerViewController`, on device) | `NoJunk/Features/ScanTab.swift` |
| Look up the product by barcode in Open Food Facts | `NoJunk/Data/OpenFoodFactsClient.swift` |
| Find additives, seed oils, palm oil, hidden sugars | `NoJunk/Scoring/IngredientRules.swift` |
| Nutrition points (Nutri-Score method) | `NoJunk/Scoring/NutritionScore.swift` |
| Combine into the ZeroJunk score | `NoJunk/Scoring/NoJunkScorer.swift` |
| Result screen | `NoJunk/Features/ProductScreen.swift` |
| Scan history (on device only) | `NoJunk/Data/HistoryStore.swift` |

## The score
- 50% nutrition, 30% ingredients, 10% processing (NOVA), 10% clean bonus (organic, short ingredient list)
- Missing parts are left out and the rest re-weighted. Too little data shows "Not enough label data to be sure".
- A high-risk additive (e.g. Red 40, titanium dioxide, nitrites) or hydrogenated oil caps the score at 39 (Ugly).
- Ultra-processed food with added sugar in the first three ingredients is capped at 69 (Bad).
- Bands: 70–100 Good, 40–69 Bad, 0–39 Ugly.

The additive risk levels in `IngredientRules.swift` are a starter set. Have a nutrition expert review them before launch.

## Testing
- **Simulator:** it has no camera, so the Scan tab shows barcode entry and 10 sample products.
- **iPhone:** the live camera scanner works. Signing uses the team from the CalmCub project (`M239WX89C5`). Change it in Signing & Capabilities if needed.
- **Unit tests:** 28 tests for the rules, the nutrition maths, the scoring and Open Food Facts parsing. Run them with ⌘U.

## Before production
- Download the Open Food Facts data export each night into your own server instead of calling their API on every scan.
- Credit Open Food Facts (ODbL licence). The result screen already does.
- Add the "product not found" flow: photograph the label, read the text, review it, then publish.
- Add healthier swaps: the best-scoring product in the same category.
