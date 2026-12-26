/* ZeroJunk plate builder: the protein calculator and calorie calculator pages.
   <section data-plate="protein"> or data-plate="calories". Nothing is sent or saved. */
(function () {
  "use strict";
  var root = document.querySelector("[data-plate]");
  if (!root || !window.ZJ) return;
  var ZJ = window.ZJ, mode = root.getAttribute("data-plate");
  var $ = function (sel) { return root.querySelector(sel); };
  var plate = [];

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function fmt(n, d) { return ZJ.round(n, d == null ? 0 : d).toLocaleString("en-IN"); }
  function g(n) { return fmt(n, n < 10 ? 1 : 0) + " g"; }

  // ---------- food picker
  var input = $("[data-food]"), list = $("[data-food-list]"), portion = $("[data-portion]"), qty = $("[data-qty]"), info = $("[data-food-info]");
  ZJ.foods.slice().sort(function (a, b) { return a.name.localeCompare(b.name); }).forEach(function (f) {
    var o = document.createElement("option");
    o.value = f.name;
    list.appendChild(o);
  });
  var current = null;

  function findFood(text) {
    var t = text.trim().toLowerCase();
    if (!t) return null;
    return ZJ.foods.filter(function (f) { return f.name.toLowerCase() === t; })[0] ||
      ZJ.foods.filter(function (f) { return f.name.toLowerCase().indexOf(t) === 0; })[0] ||
      ZJ.foods.filter(function (f) { return f.name.toLowerCase().indexOf(t) >= 0; })[0] || null;
  }

  function choose(food) {
    current = food;
    portion.textContent = "";
    if (!food) { info.textContent = ""; return; }
    food.portions.forEach(function (p, i) {
      var o = el("option", null, p[0] + " (" + p[1] + " g)");
      o.value = String(i);
      portion.appendChild(o);
    });
    var o = el("option", null, "grams");
    o.value = "-1";
    portion.appendChild(o);
    var p = food.per100;
    info.textContent = food.name + ": " + fmt(p[0]) + " kcal and " + g(p[1]) + " protein per 100 g.";
  }

  input.addEventListener("change", function () { choose(findFood(input.value)); });
  input.addEventListener("input", function () {
    var exact = ZJ.foods.filter(function (f) { return f.name === input.value; })[0];
    if (exact) choose(exact);
  });
  portion.addEventListener("change", function () {
    if (portion.value === "-1" && Number(qty.value) < 10) qty.value = "100";
    if (portion.value !== "-1" && Number(qty.value) >= 10) qty.value = "1";
  });

  function add(food, portionIndex, amount) {
    if (!food || !(amount > 0)) return false;
    plate.push({ food: food, portion: portionIndex, qty: amount });
    render();
    return true;
  }

  $("[data-add]").addEventListener("click", function () {
    var food = current || findFood(input.value);
    if (!food) { info.textContent = "Pick a food from the list."; input.focus(); return; }
    if (!current) choose(food);
    if (add(food, Number(portion.value), Number(qty.value))) {
      input.value = ""; qty.value = "1"; current = null; portion.textContent = ""; info.textContent = "";
      input.focus();
    }
  });
  input.addEventListener("keydown", function (e) {
    if (e.key === "Enter") { e.preventDefault(); $("[data-add]").click(); }
  });
  root.querySelectorAll("[data-quick]").forEach(function (b) {
    b.addEventListener("click", function () {
      var parts = b.getAttribute("data-quick").split("|");
      add(ZJ.food(parts[0]), Number(parts[1] || 0), Number(parts[2] || 1));
    });
  });
  $("[data-clear]").addEventListener("click", function () { plate = []; render(); });

  // ---------- targets
  function proteinTarget() {
    var w = Number($("[data-weight]").value);
    return ZJ.proteinTarget(w, $("[data-level]").value);
  }
  function calorieTarget() {
    var need = ZJ.calorieNeed({
      sex: $("[data-sex]").value, age: Number($("[data-age]").value), height: Number($("[data-height]").value),
      weight: Number($("[data-weight]").value), activity: $("[data-activity]").value,
    });
    return need ? ZJ.goalCalories(need, $("[data-goal]").value, $("[data-sex]").value) : 0;
  }
  root.querySelectorAll("[data-target-input]").forEach(function (i) { i.addEventListener("input", render); i.addEventListener("change", render); });

  // ---------- results
  function render() {
    var ul = $("[data-plate-list]");
    ul.textContent = "";
    var rows = plate.map(function (item) { return ZJ.amount(item.food, item.portion, item.qty); });
    plate.forEach(function (item, i) {
      var n = rows[i];
      var li = el("li", "plate-row");
      var left = el("div");
      left.appendChild(el("strong", null, item.food.name));
      var label = item.portion < 0 ? "" : item.food.portions[item.portion][0];
      var how = item.portion < 0 ? fmt(item.qty) + " g"
        : (item.qty === 1 ? label : fmt(item.qty, 2) + " × " + label.replace(/^1 /, "")) + " (" + fmt(n.grams) + " g)";
      left.appendChild(el("span", null, how));
      li.appendChild(left);
      li.appendChild(el("span", "plate-num", mode === "protein" ? g(n.protein) : fmt(n.kcal) + " kcal"));
      var x = el("button", "plate-remove", "×");
      x.type = "button";
      x.setAttribute("aria-label", "Remove " + item.food.name);
      x.addEventListener("click", function () { plate.splice(i, 1); render(); });
      li.appendChild(x);
      ul.appendChild(li);
    });
    $("[data-empty]").hidden = plate.length > 0;
    $("[data-clear]").hidden = plate.length === 0;

    var t = ZJ.sum(rows), out = $("[data-plate-total]");
    out.textContent = "";
    var target = mode === "protein" ? proteinTarget() : calorieTarget();
    var targetOut = $("[data-target-out]");
    targetOut.textContent = target ? (mode === "protein" ? "Your daily protein target: " + g(target) : "Your estimated daily calories: " + fmt(target) + " kcal") : "";

    var big = el("div", "plate-big");
    var value = mode === "protein" ? t.protein : t.kcal;
    big.appendChild(el("span", "plate-big-num", mode === "protein" ? fmt(value, value < 10 ? 1 : 0) : fmt(value)));
    big.appendChild(el("span", "plate-big-unit", mode === "protein" ? "g protein" : "kcal"));
    out.appendChild(big);

    if (target) {
      var pct = Math.round(value / target * 100);
      var bar = el("div", "meter");
      var fill = el("span");
      fill.style.width = Math.min(100, pct) + "%";
      if (mode === "calories" && pct > 100) fill.className = "over";
      bar.appendChild(fill);
      bar.setAttribute("role", "img");
      bar.setAttribute("aria-label", pct + "% of your daily target");
      out.appendChild(bar);
      var left = target - value;
      out.appendChild(el("p", "plate-note", pct + "% of your daily target. " +
        (left > 0 ? (mode === "protein" ? g(left) + " protein to go." : fmt(left) + " kcal left.")
                  : (mode === "protein" ? "Target reached." : fmt(-left) + " kcal over."))));
    }

    var dl = el("dl", "plate-macros");
    [["Calories", fmt(t.kcal) + " kcal"], ["Protein", g(t.protein)], ["Carbs", g(t.carbs)], ["Fat", g(t.fat)], ["Fibre", g(t.fibre)]]
      .forEach(function (p) { var d = el("div"); d.appendChild(el("dt", null, p[0])); d.appendChild(el("dd", null, p[1])); dl.appendChild(d); });
    out.appendChild(dl);

    if (mode === "calories" && t.kcal > 0) {
      var kp = t.protein * 4, kc = t.carbs * 4, kf = t.fat * 9, all = kp + kc + kf;
      var split = el("div", "macro-split");
      split.setAttribute("role", "img");
      split.setAttribute("aria-label", "Calories from protein " + Math.round(kp / all * 100) + "%, carbs " + Math.round(kc / all * 100) + "%, fat " + Math.round(kf / all * 100) + "%");
      [["p", kp], ["c", kc], ["f", kf]].forEach(function (s) { var span = el("span", "ms-" + s[0]); span.style.flexGrow = String(s[1]); split.appendChild(span); });
      out.appendChild(split);
      out.appendChild(el("p", "plate-note", "Calories from protein " + Math.round(kp / all * 100) + "% · carbs " + Math.round(kc / all * 100) + "% · fat " + Math.round(kf / all * 100) + "%"));
    }
  }
  render();
  window.ZeroJunkPlate = { add: function (id, p, q) { return add(ZJ.food(id), p, q); }, plate: function () { return plate; } };
})();
