/* ZeroJunk nutrition helpers, shared by the protein calculator, calorie calculator and diet
   chart generator. Food data comes from foods.js (window.ZJ_FOODS, generated from
   tools/foods.json). Everything runs in the browser; nothing is sent or saved. */
(function (root) {
  "use strict";
  var DATA = root.ZJ_FOODS || { foods: [], groups: {} };
  var byId = {};
  DATA.foods.forEach(function (f) { byId[f.id] = f; });

  function round(n, d) { var m = Math.pow(10, d || 0); return Math.round(n * m) / m; }

  /** Nutrients in `qty` of a food's portion (or grams when portion is -1). */
  function amount(food, portionIndex, qty) {
    if (typeof food === "string") food = byId[food];
    if (!food) return null;
    var grams = portionIndex < 0 ? qty : food.portions[portionIndex][1] * qty;
    var k = grams / 100, p = food.per100;
    return { grams: grams, kcal: p[0] * k, protein: p[1] * k, carbs: p[2] * k, fat: p[3] * k, fibre: p[4] * k };
  }

  function sum(list) {
    var t = { grams: 0, kcal: 0, protein: 0, carbs: 0, fat: 0, fibre: 0 };
    list.forEach(function (n) { if (n) Object.keys(t).forEach(function (key) { t[key] += n[key]; }); });
    return t;
  }

  /** Daily protein target in grams. ICMR-NIN (2020) recommends 0.83 g per kg for healthy adults. */
  var PROTEIN_LEVELS = { general: 0.83, active: 1.2, muscle: 1.6 };
  function proteinTarget(weightKg, level) {
    return weightKg > 0 ? weightKg * (PROTEIN_LEVELS[level] || PROTEIN_LEVELS.general) : 0;
  }

  /** Estimated daily calories (Mifflin-St Jeor equation × activity). */
  var ACTIVITY = { sedentary: 1.2, light: 1.375, moderate: 1.55, very: 1.725 };
  function calorieNeed(o) {
    if (!(o.weight > 0 && o.height > 0 && o.age > 0)) return 0;
    var bmr = 10 * o.weight + 6.25 * o.height - 5 * o.age + (o.sex === "male" ? 5 : -161);
    return bmr * (ACTIVITY[o.activity] || ACTIVITY.light);
  }

  /** Calories for a goal: lose about 0.5 kg a week, keep, or gain slowly. Never below a safe floor. */
  function goalCalories(need, goal, sex) {
    var floor = sex === "male" ? 1500 : 1200;
    if (goal === "lose") return Math.max(floor, need - 500);
    if (goal === "gain") return need + 300;
    return need;
  }

  var ZJ = {
    foods: DATA.foods, groups: DATA.groups, byId: byId, food: function (id) { return byId[id]; },
    amount: amount, sum: sum, round: round,
    proteinTarget: proteinTarget, PROTEIN_LEVELS: PROTEIN_LEVELS,
    calorieNeed: calorieNeed, goalCalories: goalCalories, ACTIVITY: ACTIVITY,
  };
  root.ZJ = ZJ;
  if (typeof module !== "undefined") module.exports = ZJ;
})(typeof window !== "undefined" ? window : globalThis);
