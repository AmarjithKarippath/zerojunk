/* ZeroJunk diet chart generator: a 7-day Indian meal plan sized to a calorie target.
   General healthy eating for adults only. Runs in the browser; nothing is sent or saved. */
(function (root) {
  "use strict";
  var ZJ = root.ZJ;

  // Share of the day's calories per meal.
  var SLOTS = [
    ["breakfast", "Breakfast", 0.25], ["mid", "Mid-morning", 0.10], ["lunch", "Lunch", 0.30],
    ["evening", "Evening snack", 0.10], ["dinner", "Dinner", 0.25],
  ];

  // Meal templates. Each item: [food id, portion index, quantity, step]. Step 0 keeps the amount
  // fixed; otherwise the amount scales to the meal's calories in steps of that size.
  // Diet: v vegetarian (fits every plan), e needs eggs, n needs meat or fish.
  var MEALS = {
    breakfast: [
      ["v", [["poha", 0, 1, 0.5], ["curd", 0, 0.5, 0]]],
      ["v", [["idli", 0, 3, 1], ["sambar", 0, 1, 0]]],
      ["v", [["oats", 0, 1, 0.5], ["toned-milk", 0, 1, 0], ["banana", 0, 0.5, 0]]],
      ["v", [["aloo-paratha", 0, 1, 1], ["curd", 0, 1, 0]]],
      ["v", [["dosa", 0, 2, 1], ["sambar", 0, 1, 0]]],
      ["v", [["upma", 0, 1, 0.5], ["toned-milk", 1, 1, 0]]],
      ["v", [["brown-bread", 0, 2, 1], ["paneer", 1, 1, 0], ["salad", 0, 0.5, 0]]],
      ["e", [["egg", 0, 2, 1], ["brown-bread", 0, 2, 1], ["toned-milk", 1, 1, 0]]],
    ],
    mid: [
      ["v", [["banana", 0, 1, 0]]],
      ["v", [["apple", 0, 1, 0]]],
      ["v", [["papaya", 0, 1, 0], ["almonds", 0, 1, 0.5]]],
      ["v", [["orange", 0, 1, 0], ["peanuts", 0, 0.5, 0.5]]],
      ["v", [["curd", 0, 1, 0]]],
      ["e", [["egg", 0, 1, 0], ["orange", 0, 1, 0]]],
    ],
    lunch: [
      ["v", [["roti", 0, 2, 1], ["dal", 0, 1, 0.5], ["mixed-veg", 0, 1, 0], ["salad", 0, 1, 0], ["curd", 0, 0.5, 0]]],
      ["v", [["rice", 0, 1, 0.5], ["rajma-curry", 0, 1, 0.5], ["salad", 0, 1, 0]]],
      ["v", [["rice", 0, 1, 0.5], ["sambar", 0, 1, 0], ["mixed-veg", 0, 1, 0], ["curd", 0, 1, 0]]],
      ["v", [["roti", 0, 2, 1], ["chole", 0, 1, 0.5], ["salad", 0, 1, 0]]],
      ["v", [["roti", 0, 2, 1], ["palak-paneer", 0, 1, 0.5], ["salad", 0, 1, 0]]],
      ["v", [["brown-rice", 0, 1, 0.5], ["dal", 0, 1, 0.5], ["aloo-sabzi", 0, 0.5, 0], ["salad", 0, 1, 0]]],
      ["e", [["roti", 0, 2, 1], ["egg-curry", 0, 1, 0], ["salad", 0, 1, 0]]],
      ["n", [["rice", 0, 1, 0.5], ["chicken-curry", 0, 1, 0.5], ["salad", 0, 1, 0]]],
      ["n", [["roti", 0, 2, 1], ["fish-curry", 0, 1, 0.5], ["mixed-veg", 0, 1, 0]]],
    ],
    evening: [
      ["v", [["sprouts", 0, 1, 0], ["chai", 0, 1, 0]]],
      ["v", [["chana", 0, 0.5, 0.5], ["salad", 0, 0.5, 0]]],
      ["v", [["peanuts", 0, 1, 0], ["chai", 0, 1, 0]]],
      ["v", [["curd", 0, 1, 0], ["papaya", 0, 1, 0]]],
      ["v", [["soya-chunks", 0, 0.5, 0], ["salad", 0, 0.5, 0]]],
      ["e", [["egg-white", 0, 2, 0], ["chai", 0, 1, 0]]],
    ],
    dinner: [
      ["v", [["roti", 0, 2, 1], ["dal", 0, 1, 0.5], ["mixed-veg", 0, 1, 0]]],
      ["v", [["veg-pulao", 1, 1.5, 0.5], ["curd", 0, 1, 0]]],
      ["v", [["roti", 0, 2, 1], ["palak-paneer", 0, 1, 0.5], ["salad", 0, 1, 0]]],
      ["v", [["dosa", 0, 2, 1], ["sambar", 0, 1, 0.5]]],
      ["v", [["roti", 0, 2, 1], ["moong-dal", 0, 1, 0.5], ["aloo-sabzi", 0, 0.5, 0], ["salad", 0, 1, 0]]],
      ["v", [["rice", 0, 1, 0.5], ["moong-dal", 0, 1, 0.5], ["curd", 0, 0.5, 0], ["salad", 0, 1, 0]]],
      ["e", [["roti", 0, 2, 1], ["egg-curry", 0, 1, 0], ["mixed-veg", 0, 0.5, 0]]],
      ["n", [["roti", 0, 2, 1], ["chicken-breast", 0, 1, 0.5], ["mixed-veg", 0, 1, 0]]],
      ["n", [["rice", 0, 1, 0.5], ["fish", 0, 1, 0.5], ["mixed-veg", 0, 1, 0]]],
    ],
  };
  var ALLOWED = { veg: ["v"], egg: ["v", "e"], nonveg: ["v", "e", "n"] };
  var DAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"];

  // Small seeded random generator, so "New plan" gives a different but repeatable week.
  function rng(seed) {
    var s = seed >>> 0 || 1;
    return function () { s ^= s << 13; s ^= s >>> 17; s ^= s << 5; return ((s >>> 0) % 100000) / 100000; };
  }
  function shuffle(list, rand) {
    var a = list.slice();
    for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rand() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t; }
    return a;
  }

  /** Scales a meal template to roughly `kcal` calories. */
  function sizeMeal(items, kcal) {
    var base = ZJ.sum(items.map(function (it) { return ZJ.amount(it[0], it[1], it[2]); })).kcal;
    var fixed = ZJ.sum(items.filter(function (it) { return !it[3]; }).map(function (it) { return ZJ.amount(it[0], it[1], it[2]); })).kcal;
    var scalable = base - fixed;
    var f = scalable > 0 ? Math.min(2.5, Math.max(0.4, (kcal - fixed) / scalable)) : 1;
    var sized = items.map(function (it) {
      var q = it[2];
      if (it[3]) q = Math.max(it[3], Math.round(q * f / it[3]) * it[3]);
      return { id: it[0], portion: it[1], qty: q, n: ZJ.amount(it[0], it[1], q) };
    });
    return { items: sized, total: ZJ.sum(sized.map(function (s) { return s.n; })) };
  }

  /** A 7-day plan: [{day, meals: [{slot, label, items, total}], total}]. */
  function plan(opts) {
    var rand = rng(opts.seed || 1), allowed = ALLOWED[opts.diet] || ALLOWED.veg;
    var pools = {};
    SLOTS.forEach(function (s) {
      var options = MEALS[s[0]].filter(function (m) { return allowed.indexOf(m[0]) >= 0; });
      // Non-vegetarian plans lean towards their own meals at lunch and dinner.
      if (opts.diet !== "veg" && (s[0] === "lunch" || s[0] === "dinner")) {
        var own = options.filter(function (m) { return m[0] !== "v"; });
        options = options.concat(own);
      }
      pools[s[0]] = shuffle(options, rand);
    });
    return DAYS.map(function (day, d) {
      var meals = SLOTS.map(function (s) {
        var pool = pools[s[0]];
        var meal = sizeMeal(pool[d % pool.length][1], opts.kcal * s[2]);
        return { slot: s[0], label: s[1], items: meal.items, total: meal.total };
      });
      // Big targets: portions are capped at everyday sizes, so top up the snacks with simple extras.
      var extras = [["toned-milk", 0, "evening"], ["banana", 0, "mid"], ["peanuts", 0, "evening"], ["roti", 0, "lunch"], ["roti", 0, "dinner"], ["almonds", 0, "mid"]];
      var total = ZJ.sum(meals.map(function (m) { return m.total; }));
      for (var x = 0; x < extras.length && total.kcal < opts.kcal * 0.95; x++) {
        var e = extras[x], meal = meals.filter(function (m) { return m.slot === e[2]; })[0];
        var have = meal.items.filter(function (it) { return it.id === e[0] && it.portion === e[1]; })[0];
        if (have) { have.qty += 1; have.n = ZJ.amount(have.id, have.portion, have.qty); }
        else meal.items.push({ id: e[0], portion: e[1], qty: 1, n: ZJ.amount(e[0], e[1], 1) });
        meal.total = ZJ.sum(meal.items.map(function (it) { return it.n; }));
        total = ZJ.sum(meals.map(function (m) { return m.total; }));
      }
      return { day: day, meals: meals, total: total };
    });
  }

  function shortName(food) { return food.name.replace(/\s*\(.*\)$/, ""); }
  function frac(q) {
    var whole = Math.floor(q), rest = Math.round((q - whole) * 4) / 4;
    var f = { 0.25: "¼", 0.5: "½", 0.75: "¾" }[rest] || "";
    return whole ? String(whole) + f : (f || "0");
  }
  function plural(text) {
    // "medium roti" -> "medium rotis", "glass (250 ml)" -> "glasses (250 ml)"; sizes stay as they are.
    return text.replace(/^([^(]*?)([a-z]+)(\s*\(.*\))?$/, function (m, pre, word, tail) {
      if (/^(medium|small|large)$/.test(word) || /[^s]s$/.test(word)) return m;
      return pre + word + (/(sh|ch|x|ss)$/.test(word) ? "es" : "s") + (tail || "");
    });
  }
  function amountText(item) {
    var food = ZJ.food(item.id), p = food.portions[item.portion], label = p[0], q = item.qty;
    if (/serving/.test(label)) return Math.round(p[1] * q) + " g" + (/dry/.test(label) ? " (dry)" : "");
    var m = label.match(/^(\d+(?:\.\d+)?) (.*)$/);
    if (!m || /^(g|ml)\b/.test(m[2])) return q === 1 ? label : frac(q) + " × " + label;
    var n = Number(m[1]) * q;
    return frac(n) + " " + (n > 1 ? plural(m[2]) : m[2]);
  }

  var api = { plan: plan, sizeMeal: sizeMeal, amountText: amountText, frac: frac, shortName: shortName, MEALS: MEALS, SLOTS: SLOTS };
  root.ZeroJunkDiet = api;
  if (typeof module !== "undefined") module.exports = api;

  // ---------- page
  if (typeof document === "undefined") return;
  var form = document.querySelector("[data-diet]");
  if (!form) return;
  var out = document.querySelector("[data-diet-result]");
  var seed = 1;
  var $ = function (sel) { return form.querySelector(sel); };

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function fmt(n) { return Math.round(n).toLocaleString("en-IN"); }

  function computed() {
    var need = ZJ.calorieNeed({ sex: $("[name=sex]").value, age: Number($("[name=age]").value), height: Number($("[name=height]").value), weight: Number($("[name=weight]").value), activity: $("[name=activity]").value });
    return need ? Math.round(ZJ.goalCalories(need, $("[name=goal]").value, $("[name=sex]").value) / 50) * 50 : 0;
  }
  var kcalInput = $("[name=kcal]"), touched = false;
  kcalInput.addEventListener("input", function () { touched = kcalInput.value !== ""; });
  form.querySelectorAll("[data-recalc]").forEach(function (i) {
    i.addEventListener("input", function () { if (!touched) { var c = computed(); kcalInput.value = c ? String(c) : ""; } });
    i.addEventListener("change", function () { if (!touched) { var c = computed(); kcalInput.value = c ? String(c) : ""; } });
  });

  function render() {
    var kcal = Number(kcalInput.value) || computed();
    var status = $("[data-diet-status]");
    if (!(kcal >= 1000 && kcal <= 4000)) {
      status.textContent = "Fill in your details, or enter daily calories between 1,000 and 4,000.";
      return;
    }
    status.textContent = "";
    kcalInput.value = String(kcal);
    var diet = $("[name=diet]").value;
    var week = plan({ kcal: kcal, diet: diet, seed: seed });
    out.textContent = "";
    var avgK = week.reduce(function (s, d) { return s + d.total.kcal; }, 0) / 7;
    var avgP = week.reduce(function (s, d) { return s + d.total.protein; }, 0) / 7;
    var dietName = { veg: "Vegetarian", egg: "Eggetarian", nonveg: "Non-vegetarian" }[diet];
    var goalName = { lose: "lose weight", keep: "keep your weight", gain: "gain weight" }[$("[name=goal]").value];
    var head = el("div", "diet-head");
    head.appendChild(el("h2", null, "Your 7-day " + dietName.toLowerCase() + " diet chart"));
    head.appendChild(el("p", null, "Target " + fmt(kcal) + " kcal a day to " + goalName + ". This week averages " + fmt(avgK) + " kcal and " + fmt(avgP) + " g protein a day."));
    var actions = el("div", "cta-row diet-actions");
    var again = el("button", "btn btn-secondary", "New plan");
    again.type = "button";
    again.addEventListener("click", function () { seed += 1; render(); });
    var print = el("button", "btn btn-primary", "Print or save as PDF");
    print.type = "button";
    print.addEventListener("click", function () { window.print(); });
    actions.appendChild(again);
    actions.appendChild(print);
    head.appendChild(actions);
    out.appendChild(head);

    var grid = el("div", "diet-week");
    week.forEach(function (d) {
      var card = el("article", "diet-day");
      var h = el("h3", null, d.day);
      h.appendChild(el("span", null, fmt(d.total.kcal) + " kcal · " + fmt(d.total.protein) + " g protein"));
      card.appendChild(h);
      d.meals.forEach(function (m) {
        var block = el("div", "diet-meal");
        var mh = el("p", "diet-meal-name", m.label);
        mh.appendChild(el("span", null, fmt(m.total.kcal) + " kcal"));
        block.appendChild(mh);
        var ul = el("ul");
        m.items.forEach(function (it) {
          var name = shortName(ZJ.food(it.id)), amt = amountText(it);
          ul.appendChild(el("li", null, amt.toLowerCase().indexOf(name.toLowerCase().replace(/s$/, "")) >= 0 ? amt : name + ": " + amt));
        });
        block.appendChild(ul);
        card.appendChild(block);
      });
      grid.appendChild(card);
    });
    out.appendChild(grid);
    out.appendChild(el("p", "checker-note", "Portions are rounded to everyday amounts, so each day lands near your target rather than exactly on it. Cook with a little oil, and drink water through the day."));
    out.hidden = false;
    out.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  form.addEventListener("submit", function (e) { e.preventDefault(); seed = Math.floor(Math.random() * 100000) + 1; render(); });
})(typeof window !== "undefined" ? window : globalThis);
