/* ZeroJunk protein powder checker: protein per serving, sugar, sweeteners, fillers, signs of
   "amino spiking" and price per gram of protein. Runs in the browser; nothing is sent or saved. */
(function (root) {
  "use strict";

  // [label text to find, name, points off, note]
  var SWEETENERS = [
    ["aspartame", "Aspartame (951)", 15, "Classed as possibly carcinogenic by IARC (group 2B, 2023)."],
    ["951", "Aspartame (951)", 15, "Classed as possibly carcinogenic by IARC (group 2B, 2023)."],
    ["sucralose", "Sucralose (955)", 5, "Artificial sweetener. Some studies link it to gut microbiome changes."],
    ["955", "Sucralose (955)", 5, "Artificial sweetener. Some studies link it to gut microbiome changes."],
    ["acesulfame", "Acesulfame potassium (950)", 5, "Artificial sweetener, often paired with sucralose."],
    ["950", "Acesulfame potassium (950)", 5, "Artificial sweetener, often paired with sucralose."],
    ["saccharin", "Saccharin (954)", 5, "Older artificial sweetener with a bitter aftertaste."],
    ["954", "Saccharin (954)", 5, "Older artificial sweetener with a bitter aftertaste."],
    ["maltitol", "Maltitol", 5, "Sugar alcohol. Large amounts can upset the stomach."],
    ["sorbitol", "Sorbitol (420)", 3, "Sugar alcohol. Large amounts can upset the stomach."],
  ];
  var GENTLE_SWEETENERS = [["stevia", "Stevia"], ["steviol", "Stevia"], ["960", "Stevia"], ["monk fruit", "Monk fruit"], ["erythritol", "Erythritol"]];
  var FILLERS = [
    ["maltodextrin", "Maltodextrin", 10, "A cheap starch that adds carbs and bulk, not protein."],
    ["dextrose", "Dextrose", 10, "Added sugar."],
    ["sugar", "Sugar", 10, "Added sugar."],
    ["fructose", "Fructose", 10, "Added sugar."],
    ["corn syrup", "Corn syrup solids", 10, "Added sugar."],
    ["skimmed milk powder", "Skimmed milk powder", 5, "Cheaper than whey and lower in protein."],
    ["milk solids", "Milk solids", 5, "Cheaper than whey and lower in protein."],
  ];
  // Free amino acids that some brands add so a nitrogen-based lab test reads more "protein".
  var SPIKES = ["glycine", "taurine", "l-glutamine", "glutamine", "l-arginine", "arginine", "creatine", "beta-alanine", "l-carnitine"];
  var COLOURS = [["102", "Tartrazine (102)"], ["110", "Sunset Yellow (110)"], ["122", "Carmoisine (122)"], ["124", "Ponceau 4R (124)"], ["129", "Allura Red (129)"], ["133", "Brilliant Blue (133)"], ["tartrazine", "Tartrazine (102)"], ["sunset yellow", "Sunset Yellow (110)"], ["carmoisine", "Carmoisine (122)"], ["allura", "Allura Red (129)"]];
  var SOURCES = [
    ["hydrolysed whey", "Hydrolysed whey"], ["hydrolyzed whey", "Hydrolysed whey"], ["whey protein isolate", "Whey isolate"], ["whey isolate", "Whey isolate"],
    ["whey protein concentrate", "Whey concentrate"], ["whey concentrate", "Whey concentrate"], ["casein", "Casein"], ["milk protein", "Milk protein"],
    ["soy protein", "Soy protein"], ["pea protein", "Pea protein"], ["brown rice protein", "Rice protein"], ["egg white", "Egg white"],
  ];

  function hasTerm(text, term) {
    // Numbers only count as additive codes when written like one: "(955)", ", 955", "INS 955" or "E955".
    if (/^\d+$/.test(term)) return new RegExp("(ins\\s?|\\be|\\(\\s?|,\\s?)" + term + "(?!\\d)").test(text);
    return new RegExp("(^|[^a-z])" + term.replace(/[-]/g, "[- ]?") + "(?![a-z])").test(text);
  }

  function check(o) {
    var text = (o.ingredients || "").toLowerCase();
    var r = { errors: [], flags: [], good: [], sources: [], score: 100 };
    var serving = Number(o.serving), protein = Number(o.protein), sugar = o.sugar === "" || o.sugar == null ? null : Number(o.sugar);
    if (!(serving > 0) || !(protein >= 0)) { r.errors.push("Enter the serving size and protein per serving from the label."); return r; }
    if (protein > serving) { r.errors.push("Protein per serving can't be more than the serving size. Check the numbers on the label."); return r; }
    r.proteinPct = protein / serving * 100;

    if (r.proteinPct > 95) r.flags.push(["bad", "More than 95% protein", "That's above what even a pure isolate reaches. Check the label, or ask the brand for a lab report.", 0]);
    else if (r.proteinPct >= 75) r.good.push(["Protein: " + Math.round(r.proteinPct) + "% of each scoop", "Typical of a good whey concentrate or isolate."]);
    else if (r.proteinPct >= 65) { r.flags.push(["ok", "Protein: " + Math.round(r.proteinPct) + "% of each scoop", "A little low. Concentrates usually reach 70–80%, isolates 85–90%.", 10]); }
    else if (r.proteinPct >= 50) { r.flags.push(["bad", "Protein: only " + Math.round(r.proteinPct) + "% of each scoop", "A lot of each scoop is carbs, sugar or fillers.", 25]); }
    else { r.flags.push(["ugly", "Protein: only " + Math.round(r.proteinPct) + "% of each scoop", "Less than half of each scoop is protein. This is closer to a weight-gainer or a flavoured drink mix.", 40]); }

    if (sugar != null && sugar >= 0) {
      if (sugar > 5) r.flags.push(["bad", g(sugar) + " sugar per serving", "High for a protein powder. Most good ones have under 2 g.", 15]);
      else if (sugar > 2) r.flags.push(["ok", g(sugar) + " sugar per serving", "Acceptable, but many good powders have under 2 g.", 5]);
      else r.good.push([g(sugar) + " sugar per serving", "Low."]);
    }

    var seen = {};
    function once(list, kind) {
      list.forEach(function (s) {
        if (!hasTerm(text, s[0]) || seen[s[1]]) return;
        if (s[0] === "sugar" && /no added sugar|sugar[- ]free/.test(text)) return;
        seen[s[1]] = true;
        r.flags.push([s[2] >= 15 ? "ugly" : s[2] >= 10 ? "bad" : "ok", s[1], s[3], s[2], kind]);
      });
    }
    once(SWEETENERS, "sweetener");
    once(FILLERS, "filler");
    var gentle = GENTLE_SWEETENERS.filter(function (s) { return hasTerm(text, s[0]); }).map(function (s) { return s[1]; });
    gentle = gentle.filter(function (v, i) { return gentle.indexOf(v) === i; });
    if (gentle.length) r.good.push(["Sweetened with " + gentle.join(" and "), "Plant-based or low-impact sweeteners."]);

    var spikes = SPIKES.filter(function (s) { return hasTerm(text, s); }).map(function (s) { return s.replace(/^l-/, ""); });
    spikes = spikes.filter(function (v, i) { return spikes.indexOf(v) === i; });
    if (spikes.length) r.flags.push(["ugly", "Added free amino acids: " + spikes.join(", "), "Cheap amino acids can make the protein number on the label look higher than the real protein. This is called amino spiking. Ask the brand whether they're counted in the protein figure.", 20, "spike"]);
    COLOURS.forEach(function (c) {
      if (hasTerm(text, c[0]) && !seen[c[1]]) { seen[c[1]] = true; r.flags.push(["ugly", "Artificial colour: " + c[1], "Synthetic dye with an EU warning about activity and attention in children.", 15]); }
    });
    if (/proprietary blend|propriety blend|protein blend \(/.test(text)) r.flags.push(["bad", "Proprietary blend", "The label hides how much of each protein is in it, so cheaper ones may make up most of it.", 10]);
    SOURCES.forEach(function (s) { if (text.indexOf(s[0]) >= 0 && r.sources.indexOf(s[1]) < 0) r.sources.push(s[1]); });
    if (r.sources.indexOf("Whey isolate") >= 0 || r.sources.indexOf("Hydrolysed whey") >= 0) r.sources = r.sources.filter(function (s) { return s !== "Whey concentrate" || text.indexOf("concentrate") >= 0; });

    var price = Number(o.price), pack = Number(o.pack);
    if (price > 0 && pack > 0) {
      var servings = pack / serving;
      r.costPer100gProtein = price / (servings * protein) * 100;
      r.costPerServing = price / servings;
      r.servings = servings;
    }

    var off = r.flags.reduce(function (s, f) { return s + (f[3] || 0); }, 0);
    r.score = Math.max(0, Math.min(100, Math.round(100 - off)));
    if (spikes.length) r.score = Math.min(r.score, 69);
    if (r.proteinPct < 50) r.score = Math.min(r.score, 39);
    r.verdict = r.score >= 70 ? "good" : r.score >= 40 ? "bad" : "ugly";
    return r;
  }

  function g(n) { return (Math.round(n * 10) / 10) + " g"; }

  var api = { check: check };
  root.ZeroJunkPowder = api;
  if (typeof module !== "undefined") module.exports = api;

  // ---------- page
  if (typeof document === "undefined") return;
  var form = document.querySelector("[data-powder]");
  if (!form) return;
  var out = document.querySelector("[data-powder-result]");
  var compare = document.querySelector("[data-powder-compare]");
  var rows = [];
  var VERDICT = { good: ["Good", "Mostly protein, with little to worry about on the label."], bad: ["Bad", "Some things to watch. There may be better value for your money."], ugly: ["Ugly", "We'd skip this one. Look for more protein per scoop and a cleaner label."] };

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function rupees(n) { return "₹" + Math.round(n).toLocaleString("en-IN"); }
  function values() {
    var v = {};
    ["name", "serving", "protein", "sugar", "price", "pack", "ingredients"].forEach(function (k) { v[k] = form.elements[k].value; });
    return v;
  }
  function item(list, level, title, detail) {
    var li = el("li", "flag flag-" + level);
    li.appendChild(el("strong", null, title));
    if (detail) li.appendChild(el("span", null, detail));
    list.appendChild(li);
  }

  function render(v) {
    var r = check(v);
    out.textContent = "";
    if (r.errors.length) { out.appendChild(el("p", "checker-empty", r.errors[0])); out.hidden = false; return; }
    var head = el("div", "checker-head verdict-" + r.verdict);
    var ring = el("div", "checker-score");
    ring.appendChild(el("span", null, String(r.score)));
    ring.appendChild(el("small", null, "/100"));
    head.appendChild(ring);
    var txt = el("div");
    txt.appendChild(el("p", "checker-verdict", VERDICT[r.verdict][0]));
    txt.appendChild(el("p", null, VERDICT[r.verdict][1]));
    txt.appendChild(el("p", "checker-meta", (v.name ? v.name + " · " : "") + (r.sources.length ? r.sources.join(", ") : "Protein source not found in the ingredients")));
    head.appendChild(txt);
    out.appendChild(head);

    var stats = el("dl", "plate-macros");
    var cells = [["Protein per scoop", Math.round(r.proteinPct) + "%"]];
    if (r.costPer100gProtein) cells.push(["Cost per 100 g protein", rupees(r.costPer100gProtein)], ["Cost per serving", rupees(r.costPerServing)], ["Servings in pack", String(Math.round(r.servings))]);
    cells.forEach(function (c) { var d = el("div"); d.appendChild(el("dt", null, c[0])); d.appendChild(el("dd", null, c[1])); stats.appendChild(d); });
    out.appendChild(stats);

    if (r.flags.length) {
      out.appendChild(el("h3", null, "What to watch"));
      var fl = el("ul", "flags");
      r.flags.forEach(function (f) { item(fl, f[0], f[1], f[2]); });
      out.appendChild(fl);
    }
    if (r.good.length) {
      out.appendChild(el("h3", null, "The good part"));
      var gl = el("ul", "flags");
      r.good.forEach(function (f) { item(gl, "good", f[0], f[1]); });
      out.appendChild(gl);
    }
    if (!v.ingredients.trim()) out.appendChild(el("p", "checker-note", "Add the ingredient list to check sweeteners, fillers and amino spiking too."));
    var add = el("button", "btn btn-secondary", "Add to comparison");
    add.type = "button";
    add.addEventListener("click", function () {
      rows.push({ name: v.name || "Powder " + (rows.length + 1), r: r });
      renderCompare();
      add.disabled = true;
      add.textContent = "Added";
    });
    var row = el("div", "cta-row");
    row.appendChild(add);
    out.appendChild(row);
    out.appendChild(el("p", "checker-note", "Based only on what you enter from the label. Look for an FSSAI licence number and, ideally, a third-party lab report."));
    out.hidden = false;
    out.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  function renderCompare() {
    compare.textContent = "";
    if (!rows.length) { compare.hidden = true; return; }
    compare.appendChild(el("h2", null, "Your comparison"));
    var wrap = el("div", "table-wrap");
    var table = el("table");
    var head = el("tr");
    ["Powder", "Protein per scoop", "₹ per 100 g protein", "Score", ""].forEach(function (h) { head.appendChild(el("th", null, h)); });
    var thead = el("thead"); thead.appendChild(head); table.appendChild(thead);
    var body = el("tbody");
    var best = rows.filter(function (x) { return x.r.costPer100gProtein; }).sort(function (a, b) { return a.r.costPer100gProtein - b.r.costPer100gProtein; })[0];
    rows.forEach(function (x, i) {
      var tr = el("tr");
      tr.appendChild(el("td", null, x.name + (x === best && rows.length > 1 ? " (cheapest protein)" : "")));
      tr.appendChild(el("td", null, Math.round(x.r.proteinPct) + "%"));
      tr.appendChild(el("td", null, x.r.costPer100gProtein ? rupees(x.r.costPer100gProtein) : "–"));
      var s = el("td", "verdict-" + x.r.verdict, x.r.score + " " + VERDICT[x.r.verdict][0]);
      tr.appendChild(s);
      var td = el("td"); var b = el("button", "plate-remove", "×"); b.type = "button"; b.setAttribute("aria-label", "Remove " + x.name);
      b.addEventListener("click", function () { rows.splice(i, 1); renderCompare(); });
      td.appendChild(b); tr.appendChild(td);
      body.appendChild(tr);
    });
    table.appendChild(body);
    wrap.appendChild(table);
    compare.appendChild(wrap);
    compare.hidden = false;
  }

  form.addEventListener("submit", function (e) { e.preventDefault(); render(values()); });
  document.querySelectorAll("[data-powder-example]").forEach(function (b) {
    b.addEventListener("click", function () {
      var ex = JSON.parse(b.getAttribute("data-powder-example"));
      Object.keys(ex).forEach(function (k) { form.elements[k].value = ex[k]; });
      render(values());
    });
  });
})(typeof window !== "undefined" ? window : globalThis);
