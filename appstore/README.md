# ZeroJunk: App Store listing kit

Everything to paste into App Store Connect for version 1.0, plus what to check before you submit.
Character counts were checked against Apple's limits.

---

## 1. App information

| Field | Value |
|---|---|
| Name (30) | **ZeroJunk: Junk Food Scanner** (27) |
| Subtitle (30) | **Ingredient & Seed Oil Checker** (29) |
| Bundle ID | `co.zerojunk.app` |
| SKU | `zerojunk-ios-001` |
| Primary language | English (U.S.) |
| Primary category | Health & Fitness |
| Secondary category | Food & Drink |
| Content rights | Uses third-party content: **Yes**. Product data from Open Food Facts (ODbL licence, credited in the app). |
| Age rating | **4+**. Answer "None" to every question. No medical treatment info, no user-generated content, no web browsing. |
| Price | Free to download. Build 1.0 (1) has no in-app purchases. Build 1.0 (2) and later have one: **ZeroJunk Lifetime**, £29.99 (see 4b). |
| Availability | All countries, or start with English-speaking markets (US, UK, CA, AU, IE, NZ). |

## 2. Version 1.0 text

**Promotional text** (170, can be changed anytime without review), 135 characters:
```
Does it have seed oils, food dyes or hidden sugar? Scan the barcode and ZeroJunk tells you in a second, with a Good, Bad or Ugly score.
```

**Keywords** (100, comma-separated, no spaces after commas), 97 characters:
```
barcode,additives,sugar,nutrition,label,healthy,dye,red 40,palm,processed,snack,cereal,chips,kids
```
Words already in the name and subtitle (zerojunk, junk, food, scanner, ingredient, seed, oil, checker) are searched automatically, so they're left out; repeating them wastes space. Apple combines words across the name, subtitle and this field, so "healthy" + "cereal", "chips" and "snack" match "healthy cereal", "healthy chips" and "healthy snacks for kids". Never add competitor names such as Yuka: Apple rejects them (guideline 2.3.7).

**Description** (4,000), 3139 characters. Each heading answers a question people search for (see the keyword table below):
```
ZeroJunk is a free food scanner app that tells you what's really in your food. Scan the barcode on any packaged food and in a second you'll see if it's Good, Bad or Ugly, with a score out of 100 and every reason in plain English.

WHAT IS JUNK FOOD, AND HOW DO I AVOID IT?
Junk food is food that's high in sugar, salt or saturated fat, low in fibre and protein, and often ultra-processed. ZeroJunk spots it for you:
• Good (70–100): real ingredients, little or no added sugar, nothing worrying
• Bad (40–69): fine now and then, but high in sugar or salt, or has a few additives
• Ugly (0–39): ultra-processed junk food that's worth swapping

DOES IT HAVE SEED OILS?
Wondering what seed oils are, or which foods have them? ZeroJunk reads the ingredient list and flags sunflower, soybean, canola, corn, cottonseed and other seed oils, so you can find seed oil free snacks without reading every label. Yes, canola oil is a seed oil, and ZeroJunk flags it.

IS PALM OIL BAD FOR YOU?
Palm oil and palm kernel oil are high in saturated fat and common in ultra-processed snacks and spreads. ZeroJunk flags both on every scan.

DOES IT HAVE RED 40 OR OTHER FOOD DYES?
Find out which foods have Red 40, Yellow 5, Yellow 6, Blue 1 and other artificial dyes. In the EU, foods with some of these colours must carry a warning label for children's activity and attention. ZeroJunk flags them on the spot.

WHAT ARE THE OTHER NAMES FOR SUGAR?
Sugar hides behind dozens of names, such as dextrose, maltodextrin, corn syrup and cane juice. ZeroJunk finds added sugar wherever it is in the ingredient list, and warns you when sugar is one of the first three ingredients.

ADDITIVES AND PRESERVATIVES, RATED BY RISK
Every additive is rated limited, moderate or high risk, based on assessments from EFSA, IARC and the US FDA. A high-risk additive caps the score at Ugly.

THE NUTRITION LABEL, MADE SIMPLE
Colour-coded bars show sugar, saturated fat, salt, fibre and protein per 100 g, using the UK traffic-light thresholds and EU nutrition claims, plus the share of your daily intake. No need to work out the label yourself.

FIND HEALTHY SNACKS, CEREAL AND CHIPS
Use ZeroJunk in the grocery aisle to compare products side by side: healthy cereal, healthy chips, low sugar snacks, healthy snacks for kids, drinks and more. Scan two products and pick the one that scores Good.

HOW THE SCORE WORKS
Nutrition counts for 50% (based on the Nutri-Score method), ingredients and additives for 30%, processing for 10% (NOVA groups) and a clean bonus for organic or short ingredient lists for 10%. The full method and its sources are in the app.

SCAN ANY FOOD BARCODE
Point your iPhone at a barcode, or type the number in. ZeroJunk looks it up in Open Food Facts, an open database of millions of products worldwide.

FREE, INDEPENDENT AND PRIVATE
• No brand can pay for a better score
• No ads and no account
• Your cart history stays on your iPhone

ZeroJunk scores are general information to help you compare packaged foods. They're not medical or dietary advice. If you have an allergy or a health condition, always read the label and follow your doctor's advice.
```

**What's new** (first version):
```
First release. Scan a barcode to see if a product is Good, Bad or Ugly, and why.
```

| URL field | Value |
|---|---|
| Support URL | https://www.zerojunk.co/contact |
| Marketing URL | https://www.zerojunk.co |
| Privacy policy URL | https://www.zerojunk.co/privacy |

**Copyright:** `2026 <your name or company>`. Use the same name as the account holder.

## Keyword research (Ahrefs, US, December 2026)

Ahrefs measures Google searches, not App Store searches. Apple publishes no search data, but the same intents drive both. Apple ranks apps on the **name, subtitle and keywords field only**. The description isn't indexed in App Store search, but Google indexes the apps.apple.com page and AI assistants quote it, so it's written in question-and-answer form for answer engines (AEO).

| Keyword | Volume | KD | Used in |
|---|---|---|---|
| seed oils | 44,000 | 17 | Subtitle, description heading |
| junk food | 27,000 | 8 | Name, description heading |
| food barcode scanner | 150 | 38 | Name + keywords field ("barcode") |
| scan food barcode | 20 | 1 (traffic potential 16,000) | Keywords field, description heading |
| app to scan food ingredients | 30 | 0 (traffic potential 7,800) | Subtitle + description |
| nutrition label scanner | 20 | 1 | Keywords field ("nutrition", "label"), description |
| toxic ingredients in food | 20 | 11 | Keywords field ("toxic") |
| healthy grocery list | 150 | 10 | Keywords field ("healthy", "grocery") |
| food scanner app / food scanner | 900 / 700 | 61 / 65 | Name, as a long-term goal |
| ingredient checker | 13,000 | 64 | Subtitle, as a long-term goal |

**Questions answered in the description** (low KD, for Google and AI answers):

| Question / topic | Volume | KD |
|---|---|---|
| healthy cereal | 26,000 | 2 |
| is palm oil bad for you | 24,000 | 18 |
| healthy snacks for kids | 24,000 | 6 |
| what are seed oils | 23,000 | 14 |
| healthy chips | 23,000 | 0 |
| is canola oil a seed oil | 6,500 | 11 |
| palm oil bad for you | 5,300 | 3 |
| low sugar snacks | 2,100 | 0 |
| is red 40 bad | 1,500 | 4 |
| how to avoid junk food | 1,200 | 8 |
| is red 40 banned in europe | 1,100 | 7 |
| what is junk food | 700 | 1 |
| seed oil free / seed oil free snacks | 600 / 400 | 0 / 0 |
| what foods have red dye 40 | 500 | 16 |
| foods with seed oils | 350 | 0 |
| names for sugar | 300 | 8 |

Every claim in the description matches what the app does. Its scoring rules flag all the seed oils, palm oil, dyes and sugar names listed.

Avoided: "healthy food app" (KD 66), "clean eating app" (KD 71), "food checker app" (KD 73), "ingredient scanner app" (KD 75). Most head terms roll up to "yuka app", so a new app can't win them yet.

"apps like yuka" (300, KD 0) and "yuka alternative" (40, KD 0) are easy wins, but only on the website and blog, never in App Store text.

## 3. Screenshots

Upload `screenshots/final/1-ugly.jpg` to `5-history.jpg` in that order, under **iPhone 6.9" Display**.
They're 1320 × 2868 with no transparency, and Apple scales them down for smaller iPhones.

1. Spot junk food in one scan (Nutella, Ugly 32)
2. Find food that's actually good (oats, Good 89)
3. Every reason in plain English (Pop-Tarts warnings)
4. Sugar, fat and salt at a glance (score and nutrition bars)
5. Keep track of what you buy (History)

`screenshots/raw/` has the plain captures without captions; Apple accepts those too.
To retake: build the app for the iPhone 18 Pro Max Simulator, then run the `simctl launch ... -screenshotBarcode` commands in `../website/README.md`. Run `swift appstore/make_screenshots.swift appstore/screenshots` to add the captions again.

### iPhone Duo screenshots

Upload these under the **iPhone Duo** tab, in the same order (1 to 5). Captured on the iPhone Duo Simulator at Apple's exact sizes, with captions:
- Outer display, 1398 × 2034: `screenshots/duo/outer-1398x2034/`
- Inner display, 2853 × 2007 (landscape, an accepted inner size): `screenshots/duo/inner-2853x2007/`

Apple requires Duo screenshots from April 2027 for apps built with the iOS 27.1 SDK or later. Adding them now earns the "made for iPhone Duo" badge.
To redo them: capture the raws into `screenshots/duo/raw-outer` and `raw-inner` with `xcrun simctl io <duo> screenshot --display=<display UUID>`, using `simctl io <duo> enumerate` to find the 1398 × 2034 and 2007 × 2853 displays. Then run `swift appstore/make_duo_screenshots.swift`.

## 4. App Privacy answers ("nutrition label")

**Which build?** Build 1.0 (1), already uploaded, sends nothing: if you submit that build, choose **Data Not Collected**. Build 1.0 (2) and later have optional **Share stats** and **Better picks by email**. Before you submit one of those, change the answers to the ones below. Apple counts data as collected even when sharing is optional.

**Do you or your third-party partners collect data from this app?** Yes.

| Data type (App Store Connect name) | Linked to the user? | Used for tracking? | Purposes |
|---|---|---|---|
| Contact Info → **Email Address** | Yes | No | Developer's Advertising or Marketing; Product Personalization |
| Purchases → **Purchase History** (products marked Bought) | Yes | No | Analytics; Product Personalization |
| Identifiers → **User ID** (random install ID) | Yes | No | Analytics; Product Personalization |
| Usage Data → **Product Interaction** (scans, put backs, swaps, shared score cards) | Yes | No | Analytics; Product Personalization |
| User Content → **Other User Content** (product details typed or read from label photos when adding a missing product) | Yes | No | App Functionality |

Do not select: Photos or Videos, Health, Location, Contacts, Device ID, Crash Data, Performance Data.
**Tracking:** No. Nothing is combined with other companies' data and there are no ad SDKs, so the App Tracking Transparency prompt isn't needed.

`PrivacyInfo.xcprivacy` declares the same five types (linked, not tracking). Label photos are read on the device and never uploaded, so Photos or Videos is **not** collected.
Cart history still stays on the device. The barcode lookup still goes straight to Open Food Facts.
Nothing is sent until the user taps **Share stats**. The question appears right after their first Put back or Bought, or after their third lookup. Turning it off, or **About → Your data → Delete my data**, stops sending and erases the data on the server.

## 4b. In-app purchase: ZeroJunk Lifetime (build 1.0 (2) and later)

A one-time purchase that unlocks unlimited History. Free History shows the 20 most recent products, and older ones stay saved on the phone until the user buys.

**One-time setup in App Store Connect**
1. **Business → Agreements:** accept the **Paid Apps Agreement**, then add your bank account and tax forms. Purchases can't go live until these show **Active**.
2. **Business → Small Business Program:** apply, so Apple keeps 15% instead of 30%.
3. **Your app → Monetization → In-App Purchases → +:**

| Field | Value |
|---|---|
| Type | **Non-Consumable** |
| Reference name | ZeroJunk Lifetime |
| Product ID | `co.zerojunk.app.lifetime` (must match exactly; it's in `PurchaseStore.swift`) |
| Price | £29.99 (choose the UK price; Apple fills in other countries, which you can adjust) |
| Family Sharing | Off (turn it on if you want families to share it; the app works either way) |
| Display name (en-GB) | ZeroJunk Lifetime |
| Description (en-GB) | Unlimited History, for good. One payment, no subscription. |
| Review screenshot | A screenshot of the Lifetime screen: in History tap **Unlock History**, or About → **Unlock unlimited History** |
| Review notes | "Unlocks unlimited History. Free History shows the newest 20 products." |

4. When you submit build 1.0 (2), the version page has an **In-App Purchases and Subscriptions** section: add ZeroJunk Lifetime there. Apple reviews a first purchase together with a build.

**Testing**
- **In Xcode:** the NoJunk scheme uses `NoJunkTests/ZeroJunk.storekit`, so Run in the Simulator shows £29.99 and purchases work without App Store Connect. **Debug → StoreKit → Manage Transactions** lets you refund or delete test purchases.
- **On a real iPhone:** create a sandbox tester (**Users and Access → Sandbox**), then buy in a TestFlight or development build. Nothing is charged.
- The unit test `LifetimeTests` buys, relaunches and refunds against the same StoreKit file.

**App Privacy:** no change. Apple processes the payment, and the app doesn't send purchases to ZeroJunk.

## 5. Notes for App Review

Paste into **App Review Information → Notes**:
```
ZeroJunk scans food barcodes and scores products Good, Bad or Ugly using public product data from Open Food Facts (openfoodfacts.org). No account or login is needed.

To test without a physical product: on the Scan tab, tap the keyboard button (top right) and enter 3017620422003 (Nutella, scores Ugly) or 0030000010204 (Quaker oats, scores Good). If camera access is denied, the Scan tab shows barcode entry and sample products instead.

The score method and its sources (Nutri-Score method, UK FSA traffic lights, EU nutrition claims, EFSA/IARC/FDA additive assessments, NOVA processing groups) are explained in the app under the (i) About button. Scores are presented as general information, not medical advice, with a disclaimer on every result and in About.

Cart history, which feeds the monthly Good/Bad/Ugly chart in the History tab, is stored only on the device. After the first "Put back" or "Bought" tap (or the third product lookup) the app asks whether to share scan stats (products scanned, bought, put back and swapped, under a random ID, no account). Nothing is sent unless the user taps "Share stats". It can be turned off, and all shared data deleted, in About → Your data. An optional email for product suggestions can be added there too. To see the question: tap a sample product such as Cheerios, then "Put back". Every result also has a share button that sends a score card image through the standard iOS share sheet. The "Save Image" option asks for add-only photo library access, used only to save that card.

In-app purchase: ZeroJunk Lifetime (co.zerojunk.app.lifetime) is a one-time, non-consumable purchase that unlocks unlimited History. Free History shows the 20 most recent products. To see it: open About (i) → "Unlock unlimited History", or add more than 20 products with "Bought" and scroll to the end of History. "Restore purchases" is on both screens.
```
Sign-in required: **No**. Contact: your name, phone and hello@zerojunk.co.

## 6. Export compliance

`ITSAppUsesNonExemptEncryption = NO` is set in the app (it uses only Apple's standard HTTPS). App Store Connect won't ask the encryption question for each build.

---

## Before you submit: checklist

Already done in the project:
- [x] Version 1.0, build 1, iPhone only, portrait, iOS 17+
- [x] App icon 1024 × 1024, no transparency
- [x] Camera permission text explains why and says images aren't saved
- [x] Privacy manifest (`ios/NoJunk/PrivacyInfo.xcprivacy`)
- [x] In-app About screen with privacy policy, terms, support and data sources (Apple guideline 5.1.1)
- [x] Medical disclaimer on results and in About (guideline 1.4.1)
- [x] Open Food Facts credit and licence on every result
- [x] Website privacy policy matches what the app does
- [x] Screenshot launch options compile only into debug builds

Only you can do these:
- [ ] **Put the website live first.** Apple's reviewer opens the support and privacy URLs. Add `zerojunk.co` to Cloudflare, point the Namecheap nameservers at it, then run `npx wrangler deploy` in `website/`.
- [ ] Fill in the operator name, address and governing law in `website/assets/site-config.js`, so the privacy policy and terms don't show placeholders.
- [ ] In the Apple Developer account (team `M239WX89C5`), register the bundle ID `co.zerojunk.app`.
- [ ] In App Store Connect, create the app (My Apps → +), using the name, bundle ID and SKU above.
- [ ] In Xcode: select the NoJunk scheme and **Any iOS Device**, then Product → Archive → Distribute App → App Store Connect → Upload.
- [ ] Test the uploaded build on your own iPhone through TestFlight, especially the live camera scanner, which the Simulator can't test.
- [ ] Paste the text above, upload the screenshots, answer App Privacy, then **Add for Review → Submit**.

## Review risks to know about

- **Real brand names and pack photos in screenshots** (Nutella, Coca-Cola, Pop-Tarts). Scanner apps like this usually get through, because the images come from the product database. But Apple can reject screenshots that show third-party trademarks, and some brands complain about an "Ugly" label. If you want to be safer, retake the screenshots with own-brand or unbranded products. The `-screenshotBarcode` option makes that a two-minute job.
- **Health claims.** Keep the store text factual, as above: no "cures", "detox" or "lose weight" promises.
- **Missing products.** If a barcode isn't in Open Food Facts, the app says so. Reviewers sometimes scan whatever is on their desk, and the review notes give them barcodes that work.
