import os, sys
OUT = sys.argv[1]
SITE = "https://www.zerojunk.co"
UPDATED = "24 December 2026"

def head(title, desc, path):
    url = SITE + path
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
<meta name="theme-color" content="#ED2939">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{desc}">
<meta property="og:type" content="website">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{SITE}/assets/icon.svg">
<link rel="canonical" href="{url}">
<link rel="icon" type="image/svg+xml" href="/assets/icon.svg">
<link rel="stylesheet" href="/assets/style.css">
</head>
<body>
'''

def header(current):
    def link(href, label, key):
        cur = ' aria-current="page"' if key == current else ''
        return f'<a class="nav-link" href="{href}"{cur}>{label}</a>'
    return f'''<a class="skip-link" href="#main">Skip to content</a>
<header class="site-header">
  <div class="container">
    <a class="brand" href="/"><img src="/assets/icon.svg" alt="" width="36" height="36">ZeroJunk</a>
    <nav class="nav" aria-label="Main">
      {link("/#how", "How it works", "how")}
      {link("/blog/", "Blog", "blog")}
      {link("/about", "About", "about")}
      {link("/contact", "Contact", "contact")}
      <a class="btn btn-primary btn-small" href="/#waitlist"><span class="label-long">Join the waiting list</span><span class="label-short">Join waitlist</span></a>
    </nav>
  </div>
</header>
<main id="main">
'''

FOOTER = '''
</main>
<footer class="site-footer">
  <div class="container">
    <div class="footer-top">
      <a class="brand" href="/" style="color:#fff"><img src="/assets/icon.svg" alt="" width="36" height="36">ZeroJunk</a>
      <ul class="footer-links">
        <li><a href="/ingredient-checker">Ingredient checker</a></li>
        <li><a href="/protein-calculator">Protein calculator</a></li>
        <li><a href="/calorie-calculator">Calorie calculator</a></li>
        <li><a href="/diet-chart">Diet chart</a></li>
        <li><a href="/protein-powder-checker">Protein powder checker</a></li>
        <li><a href="/blog/">Blog</a></li>
        <li><a href="/about">About</a></li>
        <li><a href="/contact">Contact</a></li>
        <li><a href="/privacy">Privacy policy</a></li>
        <li><a href="/terms">Terms of use</a></li>
        <li><a href="/cookies">Cookie policy</a></li>
        <li><button type="button" class="link-button" data-open-cookie-settings>Manage cookies</button></li>
      </ul>
    </div>
    <p class="disclaimer">ZeroJunk scores are general information to help you compare packaged foods. They aren't medical or dietary advice. If you have allergies or a health condition, always read the product label and follow your doctor's advice.<br>
    App Store is a trademark of Apple Inc. Google Play is a trademark of Google LLC. © <span data-year>2026</span> ZeroJunk.</p>
  </div>
</footer>
<script defer src="/assets/site-config.js"></script>
<script defer src="/assets/site.js"></script>
<script defer src="/assets/cookies.js"></script>
</body>
</html>
'''

PHONE_ICON = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><rect x="6" y="2.5" width="12" height="19" rx="3"/><path d="M10.5 18.5h3"/></svg>'
PLAY_ICON = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round" aria-hidden="true"><path d="M6 3.5v17l14-8.5L6 3.5Z"/></svg>'
STORE_BTNS = f'''<a class="btn btn-secondary" data-download="ios" href="#">{PHONE_ICON}<span data-download-label>Download on the App Store</span></a>'''

def waitlist_form(source):
    return f'''<form class="waitlist" action="/api/waitlist" method="post" data-waitlist-form>
          <label class="visually-hidden" for="wl-email-{source}">Email address</label>
          <input id="wl-email-{source}" type="email" name="email" required autocomplete="email" placeholder="you@example.com">
          <input type="hidden" name="source" value="{source}">
          <div class="wl-trap" aria-hidden="true"><label>Company <input type="text" name="company" tabindex="-1" autocomplete="off"></label></div>
          <button class="btn btn-primary" type="submit">Join the waiting list</button>
          <p class="wl-status" role="status" aria-live="polite"></p>
        </form>'''

def page(name, title, desc, path, current, body):
    with open(os.path.join(OUT, name), "w") as f:
        f.write(head(title, desc, path) + header(current) + body + FOOTER)

def icon(d):
    return f'<div class="icon-badge"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{d}</svg></div>'

# ---------------------------------------------------------------- blog
import blog
BLOG_POSTS = blog.build(page, waitlist_form, SITE)
import tools_pages
TOOL_PAGES = tools_pages.build(page, waitlist_form, OUT)
BLOG_CARDS = "\n".join(f'''      <article class="card post-card"><h3><a href="{p}">{t}</a></h3><p>{d}</p><p class="post-meta">{m} min read</p></article>''' for p, t, d, m in BLOG_POSTS)

# ---------------------------------------------------------------- sitemap
with open(os.path.join(OUT, "sitemap.xml"), "w") as f:
    urls = ["/", "/ingredient-checker"] + TOOL_PAGES + ["/blog/"] + [p for p, *_ in BLOG_POSTS] + ["/about", "/contact", "/privacy", "/terms", "/cookies"]
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n')
    f.write("".join(f"  <url><loc>{SITE}{u}</loc><lastmod>2026-12-23</lastmod></url>\n" for u in urls))
    f.write("</urlset>\n")

# ---------------------------------------------------------------- index
FAQ = [
 ("Is sunflower oil bad for you?", "Sunflower oil is a refined seed oil high in omega-6 fats. A little in home cooking is fine for most people, but it's in a huge share of ultra-processed food. ZeroJunk flags it on every label so you can decide."),
 ("Is vegetable oil bad for you?", "“Vegetable oil” usually means a blend of refined seed oils such as soybean, canola or corn. Like sunflower oil, it's a sign of heavy processing, and it's on our list of seed oils to avoid in everyday snacks."),
 ("Is palm oil bad for you?", "Palm oil is high in saturated fat and common in snacks, spreads and baked goods. ZeroJunk lowers a product's score when refined palm oil is a main ingredient."),
 ("What is Red 40 Lake?", "Red 40 Lake is a synthetic red dye (Allura Red AC) bound to aluminum so it doesn't dissolve in water. It's common in candy, chips and cereal, and ZeroJunk flags it wherever it appears."),
 ("Is cereal healthy?", "Some are, many aren't. Most breakfast cereals are high in added sugar and some use artificial dyes. Scan yours: ZeroJunk shows its score and suggests a healthy cereal if it's Ugly."),
 ("Is cornstarch bad for you?", "Cornstarch is a refined carbohydrate with almost no nutrients. A little as a thickener is fine, but it adds to a product's processing level in our score."),
 ("Is microwave popcorn bad for you?", "It depends on the brand. Many contain artificial butter flavoring, palm oil and a lot of salt. Scan the box to see its score, or swap for plain kernels."),
 ("Is ramen bad for you?", "Instant ramen is usually high in sodium and refined oil, often with additives such as TBHQ. Fresh ramen made with whole ingredients is a different story. Scan the pack to know."),
 ("Is ZeroJunk free?", "Yes. Scanning, scores and your 20 most recent History items are free, with no ads. ZeroJunk Lifetime, a one-time purchase with no subscription, unlocks unlimited History."),
]
faq_html = "\n".join(f'      <details><summary>{q}</summary><p>{a}</p></details>' for q, a in FAQ)
faq_ld = ",".join('{"@type":"Question","name":%s,"acceptedAnswer":{"@type":"Answer","text":%s}}' % (__import__("json").dumps(q), __import__("json").dumps(a)) for q, a in FAQ)

index_body = f'''
<section class="hero">
  <div class="container">
    <div>
      <span class="eyebrow">Free food scanner · iPhone app coming soon</span>
      <h1>Scan it. Score it.<br>Skip the junk food.</h1>
      <p class="lead">Point your phone at any barcode. In a second ZeroJunk tells you if a product is <strong>Good</strong>, <strong>Bad</strong> or <strong>Ugly</strong>, and why: added sugar, seed oils, artificial dyes and additives, in plain English.</p>
      <div class="hero-waitlist" id="waitlist">
        <p><strong>Be first to try it.</strong> Join the waiting list and we'll email you when the iPhone app launches.</p>
        {waitlist_form("hero")}
      </div>
      <div class="cta-row" id="download">
        {STORE_BTNS}
      </div>
      <p class="cta-note" style="margin-top:14px">Free to scan · No ads · No brand can pay for a better score</p>
    </div>
    <div class="hero-shots">
      <figure class="phone phone-back"><img src="/assets/screens/oats.jpg" srcset="/assets/screens/oats-320.jpg 320w, /assets/screens/oats-460.jpg 460w, /assets/screens/oats.jpg 598w" sizes="(max-width: 860px) 182px, 217px" decoding="async" width="598" height="1300" alt="ZeroJunk app: Quaker Old Fashioned Oats scored Good, 89 out of 100, low in sugar and high in fibre."></figure>
      <figure class="phone phone-front"><img src="/assets/screens/nutella.jpg" srcset="/assets/screens/nutella-320.jpg 320w, /assets/screens/nutella-460.jpg 460w, /assets/screens/nutella.jpg 598w" sizes="(max-width: 860px) 212px, 252px" decoding="async" fetchpriority="high" width="598" height="1300" alt="ZeroJunk app: Nutella scored Ugly, 32 out of 100, flagged for high sugar, high saturated fat and palm oil."></figure>
    </div>
  </div>
</section>

<section class="section section-alt" aria-labelledby="indep-title">
  <div class="container">
    <div class="section-head">
      <h2 id="indep-title">100% independent. Zero paid scores.</h2>
      <p>The only thing that changes a score is what's on the label.</p>
    </div>
    <div class="grid-3">
      <article class="card">
        {icon('<path d="M12 3 4.5 6v5.5c0 4.6 3.1 8.3 7.5 9.5 4.4-1.2 7.5-4.9 7.5-9.5V6L12 3Z"/><path d="m8.8 12.2 2.2 2.2 4.3-4.6"/>')}
        <h3>Brands can't buy a score</h3>
        <p>Every product is rated by the same public method, whoever makes it.</p>
      </article>
      <article class="card">
        {icon('<circle cx="12" cy="12" r="9"/><path d="m5.6 5.6 12.8 12.8"/>')}
        <h3>No ads, ever</h3>
        <p>We never sell ad space inside the app, so nobody is paying to be on your screen.</p>
      </article>
      <article class="card">
        {icon('<path d="M3 7h18l-2 12H5L3 7Z"/><path d="M8 7a4 4 0 0 1 8 0"/>')}
        <h3>Honest funding</h3>
        <p>An optional premium plan and, later, our own store. Store products must score Good first. Same rules for our own shelf.</p>
      </article>
    </div>
  </div>
</section>

<section class="section" id="how" aria-labelledby="score-title">
  <div class="container">
    <div class="section-head">
      <h2 id="score-title">Every product gets one of three scores</h2>
      <p>Good, Bad or Ugly, out of 100, with every reason spelled out.</p>
    </div>
    <div class="score-grid">
      <article class="score-card good"><img class="score-shot" src="/assets/screens/score-oats.jpg" srcset="/assets/screens/score-oats-450.jpg 450w, /assets/screens/score-oats-675.jpg 675w, /assets/screens/score-oats.jpg 900w" sizes="(max-width: 760px) calc(100vw - 92px), 300px" decoding="async" width="900" height="599" loading="lazy" alt="Quaker oats scored Good, 89 out of 100, in the ZeroJunk app."><h3>Good</h3><span class="range">70–100</span><p>Real, whole-food ingredients. Little or no added sugar. No worrying additives.</p></article>
      <article class="score-card bad"><img class="score-shot" src="/assets/screens/score-cheerios.jpg" srcset="/assets/screens/score-cheerios-450.jpg 450w, /assets/screens/score-cheerios-675.jpg 675w, /assets/screens/score-cheerios.jpg 900w" sizes="(max-width: 760px) calc(100vw - 92px), 300px" decoding="async" width="900" height="599" loading="lazy" alt="Cheerios scored Bad, 58 out of 100, in the ZeroJunk app."><h3>Bad</h3><span class="range">40–69</span><p>Okay now and then, but too much sugar or salt, or a few additives worth knowing about.</p></article>
      <article class="score-card ugly"><img class="score-shot" src="/assets/screens/score-cola.jpg" srcset="/assets/screens/score-cola-450.jpg 450w, /assets/screens/score-cola-675.jpg 675w, /assets/screens/score-cola.jpg 900w" sizes="(max-width: 760px) calc(100vw - 92px), 300px" decoding="async" width="900" height="599" loading="lazy" alt="Coca-Cola Original scored Ugly, 23 out of 100, in the ZeroJunk app."><h3>Ugly</h3><span class="range">0–39</span><p>Ultra-processed junk food: high added sugar, seed oils, artificial dyes or several risky additives.</p></article>
    </div>
    <div class="split">
    <ul class="check-list">
      <li><strong>Added sugar.</strong> Hidden sugars under 50+ names, from cane juice to maltodextrin.</li>
      <li><strong>Seed oils.</strong> Sunflower, soybean, canola and other refined oils, flagged on every label.</li>
      <li><strong>Artificial dyes.</strong> Including Red 40 Lake, Yellow 5 and Blue 1.</li>
      <li><strong>Additives and preservatives.</strong> Each one rated by risk level, with sources.</li>
      <li><strong>Sweeteners.</strong> Sugar alcohols such as xylitol and other artificial sweeteners.</li>
      <li><strong>Processing level.</strong> How far the food is from whole-food ingredients.</li>
    </ul>
    <figure class="phone phone-solo"><img src="/assets/screens/poptarts-concerns.jpg" srcset="/assets/screens/poptarts-concerns-320.jpg 320w, /assets/screens/poptarts-concerns-460.jpg 460w, /assets/screens/poptarts-concerns.jpg 598w" sizes="232px" decoding="async" width="598" height="1300" loading="lazy" alt="ZeroJunk app: Pop-Tarts Frosted Brown Sugar Cinnamon scored Ugly, 19, with a list of concerns: high sugar, ammonia caramel, TBHQ and palm oil."></figure>
    </div>
  </div>
</section>

<section class="section section-alt" aria-labelledby="bars-title">
  <div class="container">
    <div class="section-head">
      <h2 id="bars-title">See the bars behind every score</h2>
      <p>Every score breaks down into nutrition, ingredients, processing and a clean bonus. Nutrients use the UK traffic-light thresholds, with each bar showing the share of your daily intake in 100 g.</p>
    </div>
    <ul class="bar-legend" aria-label="Bar colours">
      <li><span class="swatch good"></span>Good · Low</li>
      <li><span class="swatch bad"></span>Bad · Medium</li>
      <li><span class="swatch ugly"></span>Ugly · High</li>
    </ul>
    <div class="shot-pair">
      <figure class="shot-card"><img src="/assets/screens/breakdown.jpg" srcset="/assets/screens/breakdown-450.jpg 450w, /assets/screens/breakdown-675.jpg 675w, /assets/screens/breakdown.jpg 900w" sizes="(max-width: 760px) calc(100vw - 72px), 480px" decoding="async" width="900" height="839" loading="lazy" alt="How the score is made for Nutella: nutrition 16, ingredients 75, processing 15, clean bonus 0, shown as coloured bars."></figure>
      <figure class="shot-card"><img src="/assets/screens/nutrition.jpg" srcset="/assets/screens/nutrition-450.jpg 450w, /assets/screens/nutrition-675.jpg 675w, /assets/screens/nutrition.jpg 900w" sizes="(max-width: 760px) calc(100vw - 72px), 480px" decoding="async" width="900" height="791" loading="lazy" alt="Nutella nutrition per 100 g: energy, sugars and saturated fat marked High in red, salt Low in green."></figure>
    </div>
  </div>
</section>

<section class="section" aria-labelledby="swap-title">
  <div class="container">
    <div class="section-head">
      <h2 id="swap-title">Every Ugly comes with a Good swap</h2>
      <p>Scan something Ugly and ZeroJunk shows a cleaner product from the same aisle, right away.</p>
    </div>
    <div class="grid-3">
      <article class="card">
        <h3>Healthy cereal</h3>
        <img class="swap-img" decoding="async" src="/assets/swaps/cereal.svg" width="420" height="220" loading="lazy" alt="Swap a neon, dyed kids' cereal (Ugly) for whole grain O's with no added sugar (Good). Example products with made-up brands.">
        <p>Find healthy cereal brands with under 5 g of added sugar.</p>
      </article>
      <article class="card">
        <h3>Healthy sweet snacks</h3>
        <img class="swap-img" decoding="async" src="/assets/swaps/sweet-snacks.svg" width="420" height="220" loading="lazy" alt="Swap a king-size caramel candy bar (Ugly) for a fruit and nut bar (Good). Example products with made-up brands.">
        <p>Low sugar granola, no sugar added peanut butter and low sugar desserts that really score Good.</p>
      </article>
      <article class="card">
        <h3>Healthy salty snacks</h3>
        <img class="swap-img" decoding="async" src="/assets/swaps/salty-snacks.svg" width="420" height="220" loading="lazy" alt="Swap dyed extreme-heat rolled chips (Ugly) for sea salt kettle chips cooked in olive oil (Good). Example products with made-up brands.">
        <p>Sugar free snacks and crunchy swaps without seed oils or dyes.</p>
      </article>
    </div>
  </div>
</section>

<section class="section section-alt" aria-labelledby="life-title">
  <div class="container">
    <div class="section-head">
      <h2 id="life-title">Healthy snacks for every moment</h2>
      <p>Filters that match how you actually shop.</p>
    </div>
    <ol class="steps">
      <li><h3>Healthy snacks for work</h3><p>Scan the office vending machine or plan your desk drawer in a minute.</p></li>
      <li><h3>Healthy snacks for kids</h3><p>Hide anything with artificial dyes. Great for healthy toddler snacks and lunchboxes.</p></li>
      <li><h3>Heart healthy &amp; high protein</h3><p>Sort by sodium, saturated fat and protein. Find bars that aren't candy in disguise.</p></li>
    </ol>
  </div>
</section>

<section class="section" aria-labelledby="clean-title">
  <div class="container">
    <div class="section-head">
      <h2 id="clean-title">What is clean eating?</h2>
      <p>Clean eating means choosing food that's as close to its natural state as possible: whole ingredients, little added sugar and few additives. ZeroJunk turns that into a score you can check in the aisle.</p>
    </div>
    <div class="split">
    <div class="promise">
      {icon('<path d="M5 21c0-9 5-15 15-16-1 10-7 15-16 15"/><path d="M5 21 13 13"/>').replace('icon-badge','icon-badge" style="background:#fff')}
      <p><strong>Build your clean eating food list as you shop.</strong><br>Every scan is saved with its score, so you can see at a glance what to buy again and what to swap.</p>
    </div>
    <figure class="phone phone-solo"><img src="/assets/screens/history.jpg" srcset="/assets/screens/history-320.jpg 320w, /assets/screens/history-460.jpg 460w, /assets/screens/history.jpg 598w" sizes="232px" decoding="async" width="598" height="1300" loading="lazy" alt="ZeroJunk app scan history: Nutella 32, oats 89, Pop-Tarts 19, Cheerios 58, Coca-Cola 23, pistachios 68 and skyr 90."></figure>
    </div>
  </div>
</section>

<section class="section section-alt" aria-labelledby="store-title">
  <div class="container">
    <div class="store-band">
      <div>
        <h2 id="store-title">Coming soon: the ZeroJunk Store</h2>
        <p>A curated shop of products that pass our own test: organic where possible, low or no added sugar, no artificial dyes and minimal additives. Scan it, then buy it, in one app.</p>
      </div>
      <div class="cta-row" style="margin-top:0"><a class="btn btn-primary" data-waitlist href="/contact">Join the waitlist</a></div>
    </div>
  </div>
</section>

<section class="section" aria-labelledby="faq-title">
  <div class="narrow">
    <h2 id="faq-title">Questions people ask</h2>
    <div class="faq">
{faq_html}
    </div>
  </div>
</section>

<section class="final-cta" aria-labelledby="final-title">
  <div class="container">
    <img src="/assets/icon.svg" alt="ZeroJunk app icon" width="96" height="96">
    <h2 id="final-title">Stop guessing in the snack aisle</h2>
    <p class="lead" style="margin-inline:auto">Coming soon to iPhone. Join the waiting list and be first to try it.</p>
    {waitlist_form("footer")}
  </div>
</section>
<script type="application/ld+json">{{"@context":"https://schema.org","@type":"FAQPage","mainEntity":[{faq_ld}]}}</script>
'''
page("index.html", "ZeroJunk: Scan Food, Spot Junk Food, Find Healthy Snacks",
     "Scan any barcode to see if it's junk food. ZeroJunk flags added sugar, seed oils and dyes like Red 40, then shows healthy snacks and cereals instead.",
     "/", "home", index_body)

# ---------------------------------------------------------------- about
about_body = f'''
<div class="page"><div class="narrow">
<h1>About ZeroJunk</h1>
<p class="lead">We think you shouldn't need a chemistry degree to buy a box of cereal.</p>

<p>Food labels are written for regulators, not for people standing in an aisle with a toddler on their hip. Ingredients hide under unfamiliar names, sugar is split into five different lines, and the front of the box says “wholesome” no matter what's inside.</p>
<p>ZeroJunk reads the label for you. Scan a barcode and you get one clear score, <strong>Good</strong>, <strong>Bad</strong> or <strong>Ugly</strong>, with every reason explained in plain English and a cleaner swap when you need one.</p>

<h2>What we believe</h2>
<div class="values">
  <article class="card"><h3>Independence first</h3><p>No brand can pay for a score, and there are no ads in the app. Ever.</p></article>
  <article class="card"><h3>Show our working</h3><p>Every score comes with its reasons, and our scoring method is public.</p></article>
  <article class="card"><h3>Real food, not fear</h3><p>We flag what's worth knowing without scaring you off food. A little sugar isn't a crime; a cereal that's a third sugar is worth knowing about.</p></article>
  <article class="card"><h3>Privacy by default</h3><p>You can scan without an account. Your stats are shared only if you say yes, and you can delete them anytime.</p></article>
</div>

<h2>Where we're going</h2>
<p>The scanner is step one. Next is the <strong>ZeroJunk Store</strong>: a small, curated shop where every product has to score Good before it's allowed on the shelf. Organic where possible, low or no added sugar, no artificial dyes, minimal additives. Our own products follow exactly the same rules as everyone else's.</p>
<p><a class="btn btn-primary" data-waitlist href="/contact">Join the store waitlist</a></p>

<h2>Get in touch</h2>
<p>Ideas, a product we scored wrong, or want to work with us? Email <a data-config="email" href="mailto:hello@zerojunk.co">hello@zerojunk.co</a>.</p>
<p>ZeroJunk is run by <span data-config="operatorName">AMARJITH SUDHAKAR KARIPPATH</span> in Salford, United Kingdom.</p>
</div></div>
'''
page("about.html", "About ZeroJunk", "Why we built ZeroJunk, the independent food scanner that scores products Good, Bad or Ugly, and what's next.", "/about", "about", about_body)

# ---------------------------------------------------------------- contact
contact_body = '''
<div class="page"><div class="narrow">
<h1>Contact us</h1>
<p class="lead">Questions, ideas or a product we got wrong? We read every message.</p>
<div class="contact-card"><p>Email us at <a data-config="email" href="mailto:hello@zerojunk.co">hello@zerojunk.co</a>. We usually reply within two working days.</p><p>By post: <span data-config="operatorName">AMARJITH SUDHAKAR KARIPPATH</span>, <span data-config="operatorAddress">APT 101, OLDFILED WHARF, 4 GAYTHORN STREET, SALFORD, M5 4PP</span>, United Kingdom.</p></div>

<h2>Before you write</h2>
<ul>
  <li><strong>A product isn't found.</strong> Use “Add product” in the app and photograph the front, the ingredients and the nutrition panel. We'll add it to the database.</li>
  <li><strong>A score looks wrong.</strong> Recipes change. Tap “Report a problem” on the product page, or email us the barcode number and a photo of the current label.</li>
  <li><strong>Brands and manufacturers.</strong> Scores can't be bought or negotiated. If your product's label has changed, send us the new ingredient list and we'll update it.</li>
  <li><strong>Store waitlist.</strong> Email us with the subject “Waitlist” and we'll tell you when the ZeroJunk Store opens.</li>
  <li><strong>Privacy requests.</strong> To see or delete data we hold about you, email us. See our <a href="/privacy">privacy policy</a>.</li>
</ul>
</div></div>
'''
page("contact.html", "Contact ZeroJunk", "Get in touch with the ZeroJunk team about the app, a product score, the store waitlist or privacy.", "/contact", "contact", contact_body)

# ---------------------------------------------------------------- privacy
privacy_body = f'''
<div class="page"><div class="narrow">
<h1>Privacy policy</h1>
<p class="updated">Last updated: {UPDATED}</p>

<div class="summary">
<p><strong>The short version</strong></p>
<ul>
  <li>You can scan without an account.</li>
  <li>The camera is only used to read barcodes. Camera images aren't saved or uploaded.</li>
  <li>To look up a product, the app sends the barcode number to Open Food Facts, not your photo or location.</li>
  <li>Your scan stats and email reach us only if you choose to share them, and you can delete them anytime in the app.</li>
  <li>We don't sell your data, and there are no ads in the app.</li>
  <li>This website uses no optional cookies unless you allow them.</li>
</ul>
</div>

<h2>Who we are</h2>
<p>ZeroJunk (“we”, “us”) is run by <span data-config="operatorName">AMARJITH SUDHAKAR KARIPPATH</span>, <span data-config="operatorAddress">APT 101, OLDFILED WHARF, 4 GAYTHORN STREET, SALFORD, M5 4PP</span>. You can reach us at <a data-config="email" href="mailto:hello@zerojunk.co">hello@zerojunk.co</a>.</p>

<h2>The ZeroJunk app</h2>
<p>The app works without an account and has no ads. It doesn't track you across other companies' apps or websites. ZeroJunk only receives data from the app if you turn on <strong>Share stats</strong> or give us your email, as explained below.</p>

<h3>The camera</h3>
<p>ZeroJunk asks for camera access so you can scan barcodes. The barcode is read on your iPhone. Camera images aren't stored or sent anywhere. You can turn camera access off anytime in your iPhone's Settings and type barcodes instead.</p>

<h3>Product lookups</h3>
<p>When you scan or type a barcode, the app sends the <strong>barcode number</strong> directly to <a href="https://world.openfoodfacts.org/privacy">Open Food Facts</a>, an independent, non-profit food database, to fetch the product's ingredients and nutrition. Like any website, Open Food Facts receives the technical details needed to answer the request, such as your IP address. The request doesn't include your name, an account or a device identifier. The score is then worked out on your iPhone.</p>

<h3>What the app stores on your iPhone</h3>
<p>Your cart history (the products you add to your cart, their scores and when you added them, used for your monthly Good, Bad and Ugly chart) is stored only on your iPhone. You can delete items, or all of it, anytime from the History tab. Deleting the app deletes it too.</p>

<h3>Share stats (optional)</h3>
<p>After your first Put back or Bought (or your third product lookup), the app asks whether you want to share your scan stats. Until you answer, nothing is sent. If you tap <strong>Share stats</strong>, the app sends us the action that prompted the question and, from then on:</p>
<ul>
  <li>a <strong>random ID</strong> made when you said yes, which isn't linked to your name, Apple ID or device;</li>
  <li>the <strong>products you scan</strong>, and whether you tap <strong>Bought</strong> or <strong>Put back</strong>: barcode, name, brand, pack size, food categories, processing level, score, verdict and the time;</li>
  <li><strong>swaps</strong>: when you buy a Good product soon after putting back a similar Bad or Ugly one, which product it replaced;</li>
  <li>barcodes that <strong>weren't found</strong> in the product database, so we know which products to add;</li>
  <li>when you <strong>share a score card</strong>: which kind of card, the product on it, and the kind of app you sent it with (for example WhatsApp or Messages). We never learn who you sent it to or what you wrote;</li>
  <li>the app version.</li>
</ul>
<p>We use this to measure ZeroJunk's impact (for example, how many junk products our users leave on the shelf and how often they switch to a better one), to report anonymous totals to partners and investors, to improve the app, and to choose healthier alternatives to stock in the ZeroJunk Store. Our legal basis is your consent. We never send your camera images, location or contacts. We keep shared stats while you use the app and delete them after 3 years without activity, or sooner if you ask.</p>
<p>You can turn Share stats off anytime in <strong>About → Your data</strong>. Turning it off stops sending and drops anything not yet sent. <strong>Delete my data</strong> on the same screen erases everything we hold for your ID, and your email if you gave one.</p>

<h3>Adding a missing product (optional)</h3>
<p>If a barcode isn't in the product database, you can add the product by photographing its label. The text on the photos is read on your iPhone, and the photos are never uploaded. When you save, the app sends us the barcode and the product details you checked: name, brand, pack size, ingredients, nutrition values, whether it's a drink, and its score. We use them to add the product for everyone. They're linked to your random ID only if you share stats. The product and its front photo are also kept on your iPhone so it scores straight away next time.</p>

<h3>Sharing score cards</h3>
<p>You can share a product's score, a swap or your month as a picture with a short message. The card is made on your iPhone, and you choose where it goes using the iPhone's share sheet. The message includes a link to our website with a tag such as <code>?ref=share-warn</code>, so we can count visits and waiting-list sign-ups that come from shared cards. The card for your month uses your History and the put backs and swaps counted on your iPhone. That count stays on your iPhone. <strong>Save Image</strong> asks for permission to add pictures to your photo library, and the app can't see your existing photos.</p>

<h3>Better alternatives</h3>
<p>For Bad and Ugly products, the app searches Open Food Facts for Good products in the same category, sold in your country where possible. The search sends Open Food Facts the category and a country based on your iPhone's region setting, not your location.</p>

<h3>Better picks by email (optional)</h3>
<p>In About you can give us your email so we can suggest healthier versions of products you buy, as the ZeroJunk Store opens. If you choose to, we'll also email you offers on healthier swaps. Your email is linked to your shared stats so the suggestions fit what you actually buy. You can remove your email in the app, unsubscribe from any email, or ask us to delete it.</p>

<h3>Purchases</h3>
<p>ZeroJunk Lifetime is bought through Apple's App Store. Apple handles the payment, and we never see your card or Apple Account details. The app checks with Apple, on your iPhone, whether you own Lifetime. We don't receive or store your purchase history.</p>

<h3>Where it's kept</h3>
<p>Shared stats and emails are stored with our hosting provider, Cloudflare. Only the ZeroJunk team can see them. We publish or share only totals that can't identify you.</p>

<h3>Future features</h3>
<p>We plan to add optional features such as an account to sync your history, adding missing products and a premium plan. If a new feature collects personal data, we'll update this policy before it goes live and explain it in the app.</p>

<h2>The ZeroJunk Store (when it opens)</h2>
<p>If you buy from the ZeroJunk Store, we'll need your name, delivery address, email and order details to deliver your order. Payments will be handled by a payment provider, and we won't store your full card details. We'll update this policy with the providers we use before the store opens.</p>

<h2>This website</h2>
<ul>
  <li><strong>Cookies.</strong> We only store your cookie choices. We don't use analytics or marketing cookies today. If we add them, they'll only run if you allow them. See our <a href="/cookies">cookie policy</a>.</li>
  <li><strong>Server logs.</strong> Our hosting provider (Cloudflare) may briefly keep technical logs, such as IP address, browser type and pages requested, to keep the site secure.</li>
  <li><strong>No third-party content.</strong> The site loads no external fonts, scripts or trackers.</li>
</ul>

<h2>When you contact us or join the waitlist</h2>
<p>We use your email address and message only to reply, or to tell you when the iPhone app launches or the store opens. Waiting list emails are stored with our hosting provider, Cloudflare, and are never sold or shared. Every launch email has a way to leave the list, or you can ask us to remove you anytime.</p>

<h2>Who we share data with</h2>
<p>We use service providers to host and run ZeroJunk, such as cloud hosting, email and, later, payments and delivery. They process data only on our instructions. We may disclose information if the law requires it.</p>

<h2>Children</h2>
<p>ZeroJunk is for adults and teenagers. We don't knowingly collect personal information from children under 13 (or the minimum age where you live). If you think a child has given us information, email us and we'll delete it.</p>

<h2>International transfers</h2>
<p>Our providers may process data in other countries. Where the law requires, we use safeguards such as standard contractual clauses.</p>

<h2>Your rights</h2>
<p>Depending on where you live (for example under the UK or EU GDPR, India's DPDP Act, or US state laws such as the CCPA), you may have the right to access, correct, delete or export personal information we hold, and to object to how we use it. To make a request, email <a data-config="email" href="mailto:hello@zerojunk.co">hello@zerojunk.co</a>. You can also complain to your local data protection authority.</p>

<h2>We don't sell data</h2>
<p>We don't sell or share personal information for advertising.</p>

<h2>Changes to this policy</h2>
<p>If we change how ZeroJunk handles information, we'll update this page and the date at the top. For important changes we'll tell you in the app first.</p>
</div></div>
'''
page("privacy.html", "Privacy policy · ZeroJunk", "How the ZeroJunk app and website handle your information. No ads, no data selling, and scanning without an account.", "/privacy", "privacy", privacy_body)

# ---------------------------------------------------------------- terms
terms_body = f'''
<div class="page"><div class="narrow">
<h1>Terms of use</h1>
<p class="updated">Last updated: {UPDATED}</p>

<p>These terms cover your use of the ZeroJunk app and this website. By using either, you agree to them. ZeroJunk is provided by <span data-config="operatorName">AMARJITH SUDHAKAR KARIPPATH</span>, <span data-config="operatorAddress">APT 101, OLDFILED WHARF, 4 GAYTHORN STREET, SALFORD, M5 4PP</span> (“we”, “us”).</p>

<h2>1. What ZeroJunk is, and isn't</h2>
<p>ZeroJunk helps you compare packaged foods by scoring them Good, Bad or Ugly based on their ingredients and nutrition.</p>
<ul>
  <li><strong>Scores are general information, not medical or dietary advice.</strong> They don't take your health, allergies or needs into account.</li>
  <li><strong>Always read the label.</strong> Product data comes from manufacturers, public databases and users, and recipes change. It may be incomplete, out of date or wrong.</li>
  <li><strong>Never rely on ZeroJunk for allergies.</strong> If you or someone you're buying for has an allergy or intolerance, check the physical label every time.</li>
</ul>

<h2>2. Your account</h2>
<p>You can use ZeroJunk without an account. If you create one, keep your login details safe and tell us if you think someone else has used your account.</p>

<h2>3. Content you submit</h2>
<p>When you add a product, photos or a correction, you confirm you have the right to share it, and you give us a free, worldwide licence to use, edit and publish it in ZeroJunk. Don't submit anything unlawful, misleading, or containing other people's personal information.</p>

<h2>4. Fair use</h2>
<p>Don't misuse ZeroJunk. For example, don't scrape or bulk-download our data, interfere with the service, or try to manipulate scores.</p>

<h2>5. Scores and brands</h2>
<p>Scores come from our published method and are our opinion based on the information available. Brands can't pay for or negotiate a score. If you think a product's information is wrong, contact us with the current label and we'll review it.</p>

<h2>6. Purchases</h2>
<ul>
  <li>Scanning and scores are free. Free History shows the 20 products you added most recently. Older ones stay saved on your phone.</li>
  <li><strong>ZeroJunk Lifetime</strong> is a one-time purchase that unlocks unlimited History for as long as we offer the app. It isn't a subscription and doesn't renew. The price is shown in the app before you buy.</li>
  <li>Lifetime is tied to your Apple Account. Use <strong>Restore purchases</strong> in the app to get it back on a new device.</li>
  <li>Payment is charged to your Apple Account (or Google account) when you confirm the purchase.</li>
  <li>If we ever offer a subscription, its price and what's included will be shown before you buy.</li>
  <li>Subscriptions renew automatically unless you cancel at least 24 hours before the end of the current period.</li>
  <li>Manage or cancel subscriptions in your App Store or Google Play account settings. Deleting the app doesn't cancel a subscription.</li>
  <li>If a free trial is offered, any unused part ends when you buy a subscription.</li>
  <li>Refunds are handled by Apple or Google under their policies.</li>
</ul>

<h2>7. The ZeroJunk Store</h2>
<p>When the ZeroJunk Store opens, separate terms of sale will cover orders, delivery, returns and refunds. They'll be shown before you buy.</p>

<h2>8. Your licence to use ZeroJunk</h2>
<p>We give you a personal, non-transferable licence to use the app on devices you own or control, as allowed by the App Store or Google Play terms. You may not copy, modify, resell or reverse-engineer the app, except where the law allows it.</p>

<h2>9. The App Store and Google Play</h2>
<p>If you download ZeroJunk from Apple's App Store, Apple's Licensed Application End User Licence Agreement also applies. These terms are between you and us, not Apple. Apple isn't responsible for the app or its support. If the app fails to conform to any applicable warranty, you may notify Apple, which may refund the purchase price, if any. Apple and its subsidiaries are third-party beneficiaries of these terms and may enforce them. Google Play's terms also apply to downloads from Google Play.</p>

<h2>10. Changes and availability</h2>
<p>We may update, change or stop offering features. We'll try to give notice of significant changes.</p>

<h2>11. Disclaimers</h2>
<p>ZeroJunk is provided “as is” and “as available”. To the extent the law allows, we make no promise that product data or scores are complete, accurate or up to date.</p>

<h2>12. Limitation of liability</h2>
<p>To the extent the law allows, we aren't liable for indirect or consequential losses, or for any loss from relying on a score instead of reading a product label. Nothing in these terms limits liability that can't be limited by law, such as for death or personal injury caused by negligence, or your rights as a consumer.</p>

<h2>13. Governing law</h2>
<p>These terms are governed by the laws of <span data-config="governingLaw">England and Wales</span>, without affecting any mandatory consumer protections where you live.</p>

<h2>14. Changes to these terms</h2>
<p>We may update these terms. We'll change the date at the top, and for important changes we'll let you know in the app or on this site. Continuing to use ZeroJunk after that means you accept the updated terms.</p>

<h2>15. Contact</h2>
<p>Questions about these terms? Email <a data-config="email" href="mailto:hello@zerojunk.co">hello@zerojunk.co</a>, or write to <span data-config="operatorName">AMARJITH SUDHAKAR KARIPPATH</span>, <span data-config="operatorAddress">APT 101, OLDFILED WHARF, 4 GAYTHORN STREET, SALFORD, M5 4PP</span>.</p>
</div></div>
'''
page("terms.html", "Terms of use · ZeroJunk", "The terms for using the ZeroJunk food scanner app and website.", "/terms", "terms", terms_body)

# ---------------------------------------------------------------- cookies
cookies_body = f'''
<div class="page"><div class="narrow">
<h1>Cookie policy</h1>
<p class="updated">Last updated: {UPDATED}</p>

<div class="summary">
<p><strong>The short version:</strong> this site only stores your cookie choices. We don't use analytics or marketing cookies. You can change your choices anytime.</p>
<p style="margin:0"><button type="button" class="btn btn-primary btn-small" data-open-cookie-settings>Manage cookies</button></p>
</div>

<h2>What are cookies?</h2>
<p>Cookies, and similar technologies such as your browser's local storage, are small pieces of information a website saves on your device. Some are needed for a site to work. Others help site owners measure visits or show ads.</p>

<h2>What this website uses</h2>
<div class="table-wrap">
<table>
  <thead><tr><th scope="col">Name</th><th scope="col">Type</th><th scope="col">Purpose</th><th scope="col">Category</th><th scope="col">Kept for</th></tr></thead>
  <tbody>
    <tr><td><code>zerojunk-consent</code></td><td>Local storage</td><td>Remembers your cookie choices so we don't ask again on every page.</td><td>Strictly necessary</td><td>Until you clear it or change your choices</td></tr>
  </tbody>
</table>
</div>
<p>That's all. The site loads no external fonts, scripts, videos or trackers, so no third parties set cookies through it. Our host, Cloudflare, may set a strictly necessary security cookie to protect the site from attacks.</p>

<h2>Categories</h2>
<ul>
  <li><strong>Strictly necessary:</strong> needed for the site to work, such as remembering your cookie choices. Always on.</li>
  <li><strong>Analytics:</strong> would help us understand which pages are useful. <em>Not used today.</em></li>
  <li><strong>Marketing:</strong> would measure whether our ads work. <em>Not used today.</em></li>
</ul>
<p>If we ever add analytics or marketing tools, they'll only run after you allow them, and we'll list them in the table above.</p>

<h2 id="manage">Managing your choices</h2>
<ul>
  <li>Use <button type="button" class="link-button" data-open-cookie-settings>Manage cookies</button> here or at the bottom of any page.</li>
  <li>You can also clear cookies and site data in your browser's settings. If you do, we'll ask for your choices again.</li>
</ul>

<h2>The ZeroJunk app</h2>
<p>The ZeroJunk app doesn't use cookies. See our <a href="/privacy">privacy policy</a> for how the app handles information.</p>

<h2>Contact</h2>
<p>ZeroJunk is run by <span data-config="operatorName">AMARJITH SUDHAKAR KARIPPATH</span>, <span data-config="operatorAddress">APT 101, OLDFILED WHARF, 4 GAYTHORN STREET, SALFORD, M5 4PP</span>. Questions? Email <a data-config="email" href="mailto:hello@zerojunk.co">hello@zerojunk.co</a>.</p>
</div></div>
'''
page("cookies.html", "Cookie policy · ZeroJunk", "Which cookies the ZeroJunk website uses and how to manage your choices.", "/cookies", "cookies", cookies_body)

# ---------------------------------------------------------------- ingredient checker
EX_BISCUIT = "Refined wheat flour (maida), sugar, refined palm oil, invert syrup, milk solids, raising agents (503(ii), 500(ii)), salt, emulsifiers (322, 471), dough conditioner (223), artificial flavouring substances (vanilla)"
EX_NOODLES = "Noodles: refined wheat flour (maida), palm oil, salt, wheat gluten, thickeners (508, 412), acidity regulators (501(i), 500(i)), humectant (451(i)). Tastemaker: mixed spices, hydrolysed groundnut protein, sugar, edible starch, flavour enhancer (635), colour (150d), TBHQ"
EX_OATS = "Rolled oats (100%)"
checker_body = f'''
<div class="page"><div class="narrow checker">
<p class="eyebrow">Free tool</p>
<h1>Ingredient checker: is it junk?</h1>
<p class="lead">Paste the ingredient list from any packet. We'll flag maida, palm oil, seed oils, hidden sugar and risky additives (E and INS numbers) and give it a Good, Bad or Ugly score.</p>

<form class="checker-form" data-checker>
  <label for="ingredients"><strong>Ingredients</strong> (copy from the pack or a shopping site)</label>
  <textarea id="ingredients" rows="6" placeholder="e.g. Refined wheat flour (maida), sugar, palm oil, emulsifier (471), colour (150d)…" spellcheck="false"></textarea>
  <div class="cta-row">
    <button class="btn btn-primary" type="submit">Check ingredients</button>
  </div>
  <p class="checker-examples">Try an example:
    <button type="button" class="link-button" data-example="{EX_BISCUIT}">cream biscuit</button> ·
    <button type="button" class="link-button" data-example="{EX_NOODLES}">instant noodles</button> ·
    <button type="button" class="link-button" data-example="{EX_OATS}">plain oats</button>
  </p>
  <p class="checker-private">Checked in your browser. Nothing you paste is sent or saved.</p>
</form>

<section class="checker-result" data-checker-result hidden aria-live="polite"></section>

<div class="post-cta">
  <h2>Skip the copy-paste in the aisle</h2>
  <p>The ZeroJunk app scans the barcode and scores nutrition too. Join the waiting list for the iPhone app.</p>
  {waitlist_form("checker")}
</div>

<h2>What the checker looks for</h2>
<ul>
  <li><strong>Maida and refined flour.</strong> Wheat flour with the bran and germ removed. Labels often say "refined wheat flour".</li>
  <li><strong>Palm oil and palmolein.</strong> High in saturated fat and in most packaged snacks, biscuits and instant noodles.</li>
  <li><strong>Hydrogenated fat and vanaspati.</strong> Sources of trans fat. Any of these makes the score Ugly.</li>
  <li><strong>Refined seed oils.</strong> Sunflower, soybean, cottonseed, rice bran and "edible vegetable oil".</li>
  <li><strong>Hidden sugar.</strong> Sugar, invert syrup, liquid glucose, dextrose, maltodextrin and 20+ other names. Sugar in the first three ingredients counts more.</li>
  <li><strong>Additives by E or INS number.</strong> Indian labels list them in brackets, like "flavour enhancer (627, 631)". We rate about 80 common ones, from natural (curcumin, 100) to high risk (Red 40, 129; titanium dioxide, 171).</li>
</ul>

<h2>Questions</h2>
<div class="faq">
<details><summary>What is maida made of?</summary><p>Maida is finely milled wheat flour made only from the starchy part of the grain, with the bran and germ removed. It's then often bleached. That's why it has much less fibre than whole wheat atta.</p></details>
<details><summary>Why is palm oil bad for you?</summary><p>Palm oil is about half saturated fat. A little is fine, but it's in so many packaged foods that it adds up. It's also a sign the food is ultra-processed.</p></details>
<details><summary>What do the numbers in brackets mean?</summary><p>They're INS numbers, the international codes for food additives. In Europe the same codes start with E, so INS 211 and E211 are both sodium benzoate.</p></details>
<details><summary>Is this the same score as the app?</summary><p>Not exactly. This checks the ingredient list only. The app also uses nutrition per 100 g and how processed the food is, so a product's final score can differ.</p></details>
</div>
<p class="checker-note">General information, not medical advice. Always read the label if you have an allergy.</p>
</div></div>
<script defer src="/assets/checker.js"></script>
'''
page("ingredient-checker.html", "Ingredient checker: is it junk? Maida, palm oil &amp; additives · ZeroJunk", "Free food ingredient checker. Paste any label to flag maida, palm oil, hidden sugar and additives by E or INS number, with a Good, Bad or Ugly score.", "/ingredient-checker", "checker", checker_body)

# ---------------------------------------------------------------- 404
nf_body = '''
<div class="page"><div class="narrow" style="text-align:center">
<img src="/assets/icon.svg" alt="" width="96" height="96" style="border-radius:22px;margin:0 auto 20px">
<h1>Page not found</h1>
<p class="lead" style="margin-inline:auto">This page scored Ugly and got taken off the shelf. Let's get you back.</p>
<p><a class="btn btn-primary" href="/">Go to the home page</a></p>
</div></div>
'''
page("404.html", "Page not found · ZeroJunk", "This page doesn't exist.", "/404", "404", nf_body)
print("built")
