/* ZeroJunk ingredient checker. Runs entirely in the browser: nothing typed here is sent anywhere.
   Rules follow the iOS app (ios/NoJunk/Scoring/IngredientRules.swift), plus Indian label wording
   (INS numbers, maida, palmolein, vanaspati, liquid glucose). */
(function () {
  "use strict";
  var form = document.querySelector("[data-checker]");
  if (!form) return;

  // code: [name, risk 0-3, note]. Risk: 0 none, 1 limited, 2 moderate, 3 high.
  var ADDITIVES = {
    "102": ["Tartrazine (Yellow 5)", 3, "Artificial dye. In the EU it must carry a warning that it may affect activity and attention in children."],
    "104": ["Quinoline Yellow", 3, "Artificial dye with an EU warning about activity and attention in children."],
    "110": ["Sunset Yellow (Yellow 6)", 3, "Artificial dye with an EU warning about activity and attention in children."],
    "122": ["Carmoisine", 3, "Artificial dye with an EU warning about activity and attention in children."],
    "124": ["Ponceau 4R", 3, "Artificial dye with an EU warning about activity and attention in children."],
    "127": ["Erythrosine (Red 3)", 3, "Artificial dye. The US FDA has revoked its approval in food."],
    "129": ["Allura Red (Red 40)", 3, "Artificial dye with an EU warning about activity and attention in children."],
    "132": ["Indigo Carmine (Blue 2)", 2, "Artificial dye with no nutritional value."],
    "133": ["Brilliant Blue (Blue 1)", 2, "Artificial dye with no nutritional value."],
    "150c": ["Ammonia caramel", 2, "Colouring that can contain 4-MEI, a by-product of how it's made."],
    "150d": ["Sulphite ammonia caramel", 2, "Colouring that can contain 4-MEI, a by-product of how it's made."],
    "171": ["Titanium dioxide", 3, "Whitening agent banned as a food additive in the EU since 2022."],
    "100": ["Curcumin", 0, "Natural colour from turmeric."],
    "160a": ["Carotenes", 0, "Natural colour, as found in carrots."],
    "160c": ["Paprika extract", 0, "Natural colour from paprika."],
    "162": ["Beetroot red", 0, "Natural colour from beetroot."],
    "210": ["Benzoic acid", 2, "Preservative. Can form small amounts of benzene with vitamin C."],
    "211": ["Sodium benzoate", 2, "Preservative. Can form small amounts of benzene with vitamin C."],
    "200": ["Sorbic acid", 1, "Preservative, generally well tolerated."],
    "202": ["Potassium sorbate", 1, "Preservative, generally well tolerated."],
    "220": ["Sulphur dioxide", 2, "Sulphite preservative. A common trigger for people with sulphite sensitivity."],
    "223": ["Sodium metabisulphite", 2, "Sulphite preservative. A common trigger for people with sulphite sensitivity."],
    "249": ["Potassium nitrite", 3, "Curing salt. Nitrites in processed meat are linked to cancer risk (IARC)."],
    "250": ["Sodium nitrite", 3, "Curing salt. Nitrites in processed meat are linked to cancer risk (IARC)."],
    "251": ["Sodium nitrate", 3, "Curing salt that converts to nitrite."],
    "252": ["Potassium nitrate", 3, "Curing salt that converts to nitrite."],
    "282": ["Calcium propionate", 1, "Preservative used in bread."],
    "270": ["Lactic acid", 0, "Natural acid, also made by fermentation."],
    "319": ["TBHQ", 2, "Synthetic antioxidant used to stop oils going rancid."],
    "320": ["BHA", 3, "Synthetic antioxidant classed as possibly carcinogenic (IARC group 2B)."],
    "321": ["BHT", 2, "Synthetic antioxidant. Many brands have removed it."],
    "300": ["Ascorbic acid (vitamin C)", 0, "Vitamin C."],
    "306": ["Tocopherols (vitamin E)", 0, "Vitamin E."],
    "307": ["Alpha-tocopherol", 0, "Vitamin E."],
    "330": ["Citric acid", 0, "Natural acid, as found in citrus fruit."],
    "338": ["Phosphoric acid", 1, "Acid used in colas. High phosphate intake is a concern for some people."],
    "339": ["Sodium phosphates", 1, "Phosphate additive."],
    "340": ["Potassium phosphates", 1, "Phosphate additive."],
    "341": ["Calcium phosphates", 1, "Phosphate additive."],
    "450": ["Diphosphates", 1, "Phosphate additive, often a raising agent."],
    "451": ["Triphosphates", 1, "Phosphate additive."],
    "452": ["Polyphosphates", 1, "Phosphate additive."],
    "322": ["Lecithins", 0, "Emulsifier, usually from soy or sunflower."],
    "407": ["Carrageenan", 2, "Thickener from seaweed. Some studies link it to gut inflammation."],
    "433": ["Polysorbate 80", 2, "Synthetic emulsifier. Animal studies link it to gut microbiome changes."],
    "466": ["Carboxymethyl cellulose", 2, "Synthetic emulsifier. Studies link it to gut microbiome changes."],
    "471": ["Mono- and diglycerides of fatty acids", 1, "Emulsifier common in ultra-processed food."],
    "476": ["PGPR", 1, "Emulsifier used in chocolate."],
    "1442": ["Hydroxypropyl distarch phosphate", 1, "Modified starch."],
    "412": ["Guar gum", 0, "Natural thickener from guar beans."],
    "414": ["Gum arabic", 0, "Natural gum from acacia trees."],
    "415": ["Xanthan gum", 0, "Thickener made by fermentation."],
    "418": ["Gellan gum", 0, "Thickener made by fermentation."],
    "422": ["Glycerol", 0, "Humectant that keeps food moist."],
    "428": ["Gelatine", 0, "Animal protein used for texture."],
    "440": ["Pectin", 0, "Natural fibre from fruit."],
    "500": ["Sodium carbonates", 0, "Baking soda."],
    "503": ["Ammonium carbonates", 0, "Raising agent."],
    "501": ["Potassium carbonates", 0, "Acidity regulator."],
    "508": ["Potassium chloride", 0, "Mineral salt."],
    "336": ["Potassium tartrates", 0, "Cream of tartar."],
    "170": ["Calcium carbonate", 0, "Mineral, also a calcium source."],
    "621": ["Monosodium glutamate (MSG)", 1, "Flavour enhancer. A sign of savoury ultra-processed food."],
    "627": ["Disodium guanylate", 1, "Flavour enhancer."],
    "631": ["Disodium inosinate", 1, "Flavour enhancer."],
    "635": ["Disodium ribonucleotides", 1, "Flavour enhancer."],
    "950": ["Acesulfame K", 2, "Artificial sweetener."],
    "951": ["Aspartame", 2, "Artificial sweetener classed as possibly carcinogenic (IARC group 2B, 2023)."],
    "952": ["Cyclamates", 2, "Artificial sweetener, not allowed in the US."],
    "954": ["Saccharin", 1, "Artificial sweetener."],
    "955": ["Sucralose", 2, "Artificial sweetener."],
    "960": ["Steviol glycosides", 1, "Sweetener from the stevia plant."],
    "420": ["Sorbitol", 1, "Sugar alcohol. Large amounts can cause bloating."],
    "965": ["Maltitol", 1, "Sugar alcohol. Large amounts can cause bloating."],
    "967": ["Xylitol", 1, "Sugar alcohol. Toxic to dogs, so keep it away from pets."],
    "968": ["Erythritol", 1, "Sugar alcohol."],
    "924": ["Potassium bromate", 3, "Flour improver banned in the EU, UK, India and many other countries."]
  };
  // Additives written by name rather than number.
  var NAMES = [
    ["tartrazine", "102"], ["sunset yellow", "110"], ["carmoisine", "122"], ["ponceau", "124"], ["erythrosine", "127"],
    ["allura red", "129"], ["red 40", "129"], ["red no. 40", "129"], ["yellow 5", "102"], ["yellow 6", "110"], ["red 3", "127"],
    ["blue 1", "133"], ["brilliant blue", "133"], ["titanium dioxide", "171"], ["sodium benzoate", "211"], ["benzoic acid", "210"],
    ["potassium sorbate", "202"], ["sodium nitrite", "250"], ["potassium nitrite", "249"], ["sodium nitrate", "251"],
    ["tbhq", "319"], ["tertiary butylhydroquinone", "319"], ["bha", "320"], ["bht", "321"], ["carrageenan", "407"],
    ["polysorbate 80", "433"], ["carboxymethyl", "466"], ["monosodium glutamate", "621"], ["msg", "621"],
    ["disodium guanylate", "627"], ["disodium inosinate", "631"], ["acesulfame", "950"], ["aspartame", "951"],
    ["sucralose", "955"], ["saccharin", "954"], ["potassium bromate", "924"], ["caramel colour", "150d"], ["caramel color", "150d"],
    ["sodium metabisulphite", "223"], ["sodium metabisulfite", "223"], ["phosphoric acid", "338"]
  ];
  var SEED_OILS = [
    ["sunflower oil", "sunflower oil"], ["soybean oil", "soybean oil"], ["soya oil", "soybean oil"], ["soy oil", "soybean oil"],
    ["canola oil", "canola oil"], ["rapeseed oil", "canola oil"], ["corn oil", "corn oil"], ["maize oil", "corn oil"],
    ["cottonseed oil", "cottonseed oil"], ["cotton seed oil", "cottonseed oil"], ["safflower oil", "safflower oil"],
    ["grapeseed oil", "grapeseed oil"], ["rice bran oil", "rice bran oil"], ["vegetable oil", "vegetable oil"]
  ];
  var PALM = ["palm oil", "palmolein", "palm olein", "palm kernel", "palm fat"];
  var HYDROGENATED = ["hydrogenated", "vanaspati", "interesterified", "shortening"];
  var REFINED_FLOUR = [["maida", "maida"], ["refined wheat flour", "refined wheat flour (maida)"], ["refined flour", "refined flour"], ["enriched flour", "enriched (refined) flour"], ["bleached flour", "bleached flour"], ["white flour", "white flour"]];
  var ARTIFICIAL_FLAVOUR = ["artificial flavour", "artificial flavor", "artificial flavouring", "nature identical", "nature-identical"];
  var SUGARS = [
    ["high fructose corn syrup", "high fructose corn syrup"], ["glucose-fructose syrup", "glucose-fructose syrup"], ["liquid glucose", "liquid glucose"],
    ["glucose syrup", "glucose syrup"], ["corn syrup", "corn syrup"], ["rice syrup", "rice syrup"], ["malt syrup", "malt syrup"],
    ["golden syrup", "golden syrup"], ["invert sugar", "invert sugar"], ["invert syrup", "invert syrup"], ["cane juice", "cane juice"],
    ["brown sugar", "brown sugar"], ["cane sugar", "cane sugar"], ["coconut sugar", "coconut sugar"], ["jaggery", "jaggery"],
    ["sugar", "sugar"], ["dextrose", "dextrose"], ["maltodextrin", "maltodextrin"], ["fructose", "fructose"], ["sucrose", "sucrose"],
    ["honey", "honey"], ["agave", "agave syrup"], ["molasses", "molasses"]
  ];
  var RISK_LABEL = ["No known risk", "Limited risk", "Moderate risk", "High risk"];
  var PENALTY = [0, 5, 15, 35];

  function splitTopLevel(text) {
    var items = [], cur = "", depth = 0;
    for (var i = 0; i < text.length; i++) {
      var c = text[i];
      if ("([{".indexOf(c) >= 0) depth++;
      else if (")]}".indexOf(c) >= 0) depth = Math.max(0, depth - 1);
      else if ((c === "," || c === ";") && depth === 0) { items.push(cur); cur = ""; continue; }
      cur += c;
    }
    items.push(cur);
    return items.map(function (s) { return s.replace(/^[\s.*_:]+|[\s.*_]+$/g, ""); }).filter(Boolean);
  }

  function hasWord(text, term) {
    var re = new RegExp("(^|[^a-z])" + term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "([^a-z]|$)");
    return re.test(text);
  }

  function findCodes(text) {
    var found = {};
    // E-numbers and INS numbers: "E129", "INS 211", "ins-330".
    var re = /\b(?:e|ins)\s*-?\s*(\d{3,4}[a-d]?)(?:\s*\(?(?:i{1,3}|iv|v|vi)\)?)?/g, m;
    while ((m = re.exec(text))) found[m[1]] = true;
    // Bare numbers inside brackets after a class name, as on Indian labels: "flavour enhancers (627, 631)".
    var flat = text.replace(/\((?:i{1,3}|iv|vi?|v)\)/g, "");
    var br = /\(([^()]*)\)/g;
    while ((m = br.exec(flat))) {
      var inner = m[1];
      if (!/^[\s\d,ivxa-d&and()-]+$/.test(inner)) continue;
      var nums = inner.match(/\d{3,4}[a-d]?/g) || [];
      nums.forEach(function (n) { if (!/%/.test(inner)) found[n] = true; });
    }
    NAMES.forEach(function (p) { if (hasWord(text, p[0])) found[p[1]] = true; });
    var out = [];
    Object.keys(found).forEach(function (code) {
      var rule = ADDITIVES[code] || ADDITIVES[code.replace(/[a-d]$/, "")];
      var key = ADDITIVES[code] ? code : code.replace(/[a-d]$/, "");
      if (rule && !out.some(function (r) { return r.code === key; })) out.push({ code: key, name: rule[0], risk: rule[1], note: rule[2] });
    });
    return out.sort(function (a, b) { return b.risk - a.risk; });
  }

  function analyze(raw) {
    var text = raw.toLowerCase().replace(/^\s*ingredients?\s*:?/, "");
    var items = splitTopLevel(text);
    var r = { items: items, additives: findCodes(text), seedOils: [], palm: false, hydrogenated: false, flour: [], sugars: [], sugarTop3: false, artificial: false };
    SEED_OILS.forEach(function (p) { if (text.indexOf(p[0]) >= 0 && r.seedOils.indexOf(p[1]) < 0) r.seedOils.push(p[1]); });
    if (/edible vegetable oil|refined vegetable oil/.test(text) && r.seedOils.indexOf("vegetable oil") < 0) r.seedOils.push("vegetable oil");
    if (r.seedOils.length > 1) r.seedOils = r.seedOils.filter(function (o) { return o !== "vegetable oil"; });
    r.palm = PALM.some(function (t) { return text.indexOf(t) >= 0; });
    r.hydrogenated = HYDROGENATED.some(function (t) { return text.indexOf(t) >= 0; }) && !/non[- ]hydrogenated/.test(text);
    for (var f = REFINED_FLOUR.length - 1; f >= 0; f--) { if (text.indexOf(REFINED_FLOUR[f][0]) >= 0) { r.flour = [REFINED_FLOUR[f][1]]; break; } }
    if (/refined wheat flour/.test(text)) r.flour = ["refined wheat flour (maida)"];
    r.artificial = ARTIFICIAL_FLAVOUR.some(function (t) { return text.indexOf(t) >= 0; });
    items.forEach(function (it, i) {
      if (/no added sugar|sugar free|sugar-free/.test(it)) return;
      for (var k = 0; k < SUGARS.length; k++) {
        if (hasWord(it, SUGARS[k][0])) {
          if (r.sugars.indexOf(SUGARS[k][1]) < 0) r.sugars.push(SUGARS[k][1]);
          if (i < 3) r.sugarTop3 = true;
          break;
        }
      }
    });

    // Ingredients-only score, same weights as the app's ingredients part, out of 100.
    var score = 100, reasons = [];
    r.additives.forEach(function (a) { score -= PENALTY[a.risk]; });
    if (r.seedOils.length) { score -= 10; }
    if (r.palm) { score -= 15; }
    if (r.flour.length) { score -= 15; }
    if (r.sugars.length) { score -= r.sugarTop3 ? 20 : 8; }
    if (r.sugars.length > 2) { score -= 5; }
    if (r.artificial) { score -= 5; }
    score = Math.max(0, Math.min(100, Math.round(score)));
    var high = r.additives.some(function (a) { return a.risk === 3; });
    if (high || r.hydrogenated) score = Math.min(score, 39);
    if (r.sugarTop3 && (r.flour.length || r.additives.length >= 2)) score = Math.min(score, 69);
    r.score = score;
    r.verdict = score >= 70 ? "good" : score >= 40 ? "bad" : "ugly";
    return r;
  }

  // ---------- rendering (textContent only, never innerHTML with user text)
  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  var out = document.querySelector("[data-checker-result]");
  var VERDICT = { good: ["Good", "Mostly real ingredients. Nothing on the label worries us."], bad: ["Bad", "Some ingredients to limit. Fine now and then, not every day."], ugly: ["Ugly", "Contains ingredients we'd avoid. Look for a cleaner swap."] };

  function flag(list, level, title, detail) {
    var li = el("li", "flag flag-" + level);
    li.appendChild(el("strong", null, title));
    if (detail) li.appendChild(el("span", null, detail));
    list.appendChild(li);
  }

  function render(r) {
    out.textContent = "";
    if (!r.items.length) { out.appendChild(el("p", "checker-empty", "Paste an ingredient list to check it.")); out.hidden = false; return; }
    var head = el("div", "checker-head verdict-" + r.verdict);
    var ring = el("div", "checker-score");
    ring.appendChild(el("span", null, String(r.score)));
    ring.appendChild(el("small", null, "/100"));
    head.appendChild(ring);
    var txt = el("div");
    txt.appendChild(el("p", "checker-verdict", VERDICT[r.verdict][0]));
    txt.appendChild(el("p", null, VERDICT[r.verdict][1]));
    txt.appendChild(el("p", "checker-meta", r.items.length + " ingredients read · ingredients-only score"));
    head.appendChild(txt);
    out.appendChild(head);

    var list = el("ul", "flags");
    if (r.hydrogenated) flag(list, "ugly", "Hydrogenated or interesterified fat", "A source of trans fat or heavily processed fat (includes vanaspati and shortening). Caps the score at Ugly.");
    if (r.flour.length) flag(list, "bad", "Refined flour: " + r.flour.join(", "), "Maida is wheat flour with the bran and germ removed, so most of the fibre is gone.");
    if (r.palm) flag(list, "bad", "Palm oil or palmolein", "High in saturated fat and common in ultra-processed snacks.");
    if (r.seedOils.length) flag(list, "bad", "Refined seed oils: " + r.seedOils.join(", "), "High in omega-6 and a sign of heavy processing.");
    if (r.sugars.length) flag(list, r.sugarTop3 ? "ugly" : "bad", "Added sugar" + (r.sugars.length > 1 ? " (" + r.sugars.length + " kinds)" : "") + ": " + r.sugars.join(", "), r.sugarTop3 ? "Sugar is one of the first three ingredients, so there's a lot of it." : "Sugar is further down the list.");
    if (r.artificial) flag(list, "bad", "Artificial or nature-identical flavouring", "Flavour made in a lab rather than from the food itself.");
    if (list.children.length) { out.appendChild(el("h3", null, "What we found")); out.appendChild(list); }

    if (r.additives.length) {
      out.appendChild(el("h3", null, "Additives (" + r.additives.length + ")"));
      var al = el("ul", "flags");
      r.additives.forEach(function (a) {
        var lvl = ["good", "ok", "bad", "ugly"][a.risk];
        flag(al, lvl, a.name + " · INS " + a.code.toUpperCase() + " · " + RISK_LABEL[a.risk], a.note);
      });
      out.appendChild(al);
    }
    if (!list.children.length && !r.additives.length) out.appendChild(el("p", "checker-clean", "No refined flour, palm oil, seed oils, added sugar or risky additives found."));
    out.appendChild(el("p", "checker-note", "This checks the ingredient list only. The app also scores nutrition (sugar, salt, fat per 100 g) and processing, so its score can differ."));
    out.hidden = false;
    out.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  form.addEventListener("submit", function (e) {
    e.preventDefault();
    render(analyze(form.querySelector("textarea").value));
  });
  document.querySelectorAll("[data-example]").forEach(function (b) {
    b.addEventListener("click", function () {
      form.querySelector("textarea").value = b.getAttribute("data-example");
      render(analyze(b.getAttribute("data-example")));
    });
  });
  window.ZeroJunkChecker = { analyze: analyze };
})();
