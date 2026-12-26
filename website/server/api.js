// App analytics API: the ZeroJunk iOS app posts here, but only for installs that said yes to
// "Share stats". Data goes into the D1 database bound as ANALYTICS (see server/schema.sql).
//
//   POST /api/v1/events   { user: { id, appVersion }, events: [ ... up to 100 ... ] }
//   POST /api/v1/profile  { userId, email, marketingOk }   email null removes it
//   POST /api/v1/delete   { userId }                       erases everything for that install
//   POST /api/v1/products { userId?, product: { barcode, name, ... } }  a product added from label photos

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const EMAIL = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,24}$/;
const TYPES = new Set(["scan", "bought", "put_back", "swap", "not_found", "share"]);
const CARDS = new Set(["warn", "recommend", "swap", "month"]);
const VERDICTS = new Set(["good", "bad", "ugly"]);
const MAX_EVENTS = 100;

export async function handleApi(request, env, path) {
  if (request.method !== "POST") return json({ error: "Use POST." }, 405, { Allow: "POST" });
  if (!env.ANALYTICS) return json({ error: "Analytics is not set up." }, 503);
  if (Number(request.headers.get("Content-Length") || 0) > 256 * 1024) return json({ error: "Too large." }, 413);

  let body;
  try {
    body = await request.json();
  } catch {
    return json({ error: "Send JSON." }, 400);
  }

  switch (path) {
    case "/api/v1/events": return ingest(body, env.ANALYTICS);
    case "/api/v1/profile": return profile(body, env.ANALYTICS);
    case "/api/v1/delete": return erase(body, env.ANALYTICS);
    case "/api/v1/products": return submitProduct(body, env.ANALYTICS);
    default: return json({ error: "Not found." }, 404);
  }
}

async function ingest(body, db) {
  const userId = String(body?.user?.id || "");
  if (!UUID.test(userId)) return json({ error: "Bad user id." }, 400);
  const events = Array.isArray(body.events) ? body.events.slice(0, MAX_EVENTS) : [];
  const now = new Date().toISOString();
  const appVersion = text(body.user.appVersion, 20);

  const statements = [
    db.prepare(
      `INSERT INTO users (id, first_seen, last_seen, app_version) VALUES (?1, ?2, ?2, ?3)
       ON CONFLICT(id) DO UPDATE SET last_seen = excluded.last_seen, app_version = excluded.app_version`
    ).bind(userId, now, appVersion),
  ];

  let accepted = 0;
  for (const e of events) {
    const clean = cleanEvent(e, now);
    if (!clean) continue;
    accepted++;
    const p = clean.product;
    // A not-found barcode has no details yet, and a month card has no product.
    if (clean.type !== "not_found" && p.barcode) statements.push(
      db.prepare(
        `INSERT INTO products (barcode, name, brand, quantity, categories, nova, score, verdict, updated_at)
         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)
         ON CONFLICT(barcode) DO UPDATE SET
           name = COALESCE(excluded.name, name), brand = COALESCE(excluded.brand, brand),
           quantity = COALESCE(excluded.quantity, quantity), categories = COALESCE(excluded.categories, categories),
           nova = COALESCE(excluded.nova, nova), score = COALESCE(excluded.score, score),
           verdict = COALESCE(excluded.verdict, verdict), updated_at = excluded.updated_at`
      ).bind(p.barcode, p.name, p.brand, p.quantity, p.categories, p.nova, p.score, p.verdict, now)
    );
    if (clean.type === "share") {
      statements.push(
        db.prepare(
          `INSERT OR IGNORE INTO shares (id, user_id, card, channel, barcode, from_barcode, score, verdict, at)
           VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)`
        ).bind(clean.id, userId, clean.card, clean.channel, p.barcode || null, clean.fromBarcode, p.score, p.verdict, clean.at)
      );
      continue;
    }
    statements.push(
      db.prepare(
        `INSERT OR IGNORE INTO events (id, user_id, type, barcode, score, verdict, from_barcode, at)
         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)`
      ).bind(clean.id, userId, clean.type, p.barcode, p.score, p.verdict, clean.fromBarcode, clean.at)
    );
  }

  await db.batch(statements);
  return json({ accepted });
}

function cleanEvent(e, now) {
  if (!e || !UUID.test(String(e.id || "")) || !TYPES.has(e.type)) return null;
  const barcode = String(e.product?.barcode || "");
  const isShare = e.type === "share";
  if (isShare && !CARDS.has(e.card)) return null;
  // Every event names a product, except a month share card.
  if (!/^\d{8,14}$/.test(barcode) && !(isShare && e.card === "month" && barcode === "")) return null;

  // Phone clocks drift; anything unreadable or more than a day ahead is stamped with server time.
  const t = Date.parse(e.at);
  const at = Number.isFinite(t) && t < Date.parse(now) + 86_400_000 ? new Date(t).toISOString() : now;

  const p = e.product || {};
  const score = Number.isInteger(p.score) && p.score >= 0 && p.score <= 100 ? p.score : null;
  const categories = Array.isArray(p.categories)
    ? JSON.stringify(p.categories.filter((c) => typeof c === "string").slice(0, 40).map((c) => c.slice(0, 80)))
    : null;
  const from = String(e.fromBarcode || "");

  return {
    id: e.id.toLowerCase(),
    type: e.type,
    at,
    fromBarcode: (e.type === "swap" || (isShare && e.card === "swap")) && /^\d{8,14}$/.test(from) ? from : null,
    card: isShare ? e.card : null,
    channel: isShare ? (/^[a-z_]{1,20}$/.test(String(e.channel || "")) ? e.channel : "other") : null,
    product: {
      barcode,
      name: text(p.name, 200),
      brand: text(p.brand, 120),
      quantity: text(p.quantity, 60),
      categories,
      nova: Number.isInteger(p.nova) && p.nova >= 1 && p.nova <= 4 ? p.nova : null,
      score,
      verdict: VERDICTS.has(p.verdict) ? p.verdict : null,
    },
  };
}

async function profile(body, db) {
  const userId = String(body?.userId || "");
  if (!UUID.test(userId)) return json({ error: "Bad user id." }, 400);
  const now = new Date().toISOString();

  let email = body.email == null ? null : String(body.email).trim().toLowerCase();
  if (email === "") email = null;
  if (email && !EMAIL.test(email)) return json({ error: "That email doesn't look right." }, 400);
  const marketingOk = email && body.marketingOk ? 1 : 0;

  await db.prepare(
    `INSERT INTO users (id, first_seen, last_seen, email, email_at, marketing_ok) VALUES (?1, ?2, ?2, ?3, ?4, ?5)
     ON CONFLICT(id) DO UPDATE SET last_seen = excluded.last_seen, email = excluded.email,
       email_at = excluded.email_at, marketing_ok = excluded.marketing_ok`
  ).bind(userId, now, email, email ? now : null, marketingOk).run();
  return json({ saved: true });
}

async function erase(body, db) {
  const userId = String(body?.userId || "");
  if (!UUID.test(userId)) return json({ error: "Bad user id." }, 400);
  await db.batch([
    db.prepare("DELETE FROM events WHERE user_id = ?1").bind(userId),
    db.prepare("DELETE FROM shares WHERE user_id = ?1").bind(userId),
    db.prepare("UPDATE submissions SET user_id = NULL WHERE user_id = ?1").bind(userId),
    db.prepare("DELETE FROM users WHERE id = ?1").bind(userId),
  ]);
  return json({ deleted: true });
}

async function submitProduct(body, db) {
  const p = body?.product;
  const barcode = String(p?.barcode || "");
  if (!/^\d{8,14}$/.test(barcode)) return json({ error: "Bad barcode." }, 400);
  const userId = UUID.test(String(body.userId || "")) ? body.userId.toLowerCase() : null;
  const num = (v) => (typeof v === "number" && Number.isFinite(v) && v >= 0 && v < 10000 ? Math.round(v * 100) / 100 : null);
  const n = p.nutrients || {};
  const nutrients = JSON.stringify({
    energyKcal: num(n.energyKcal), sugars: num(n.sugars), saturatedFat: num(n.saturatedFat),
    salt: num(n.salt), fiber: num(n.fiber), protein: num(n.protein),
  });
  const score = Number.isInteger(p.score) && p.score >= 0 && p.score <= 100 ? p.score : null;

  // One person can't flood a barcode: at most 5 submissions per barcode per day.
  const recent = await db.prepare(
    "SELECT COUNT(*) AS n FROM submissions WHERE barcode = ?1 AND at >= ?2"
  ).bind(barcode, new Date(Date.now() - 86_400_000).toISOString()).first();
  if ((recent?.n || 0) >= 5) return json({ saved: false, reason: "enough for today" });

  await db.prepare(
    `INSERT INTO submissions (barcode, user_id, name, brand, quantity, ingredients, is_drink, nutrients, score, verdict, at)
     VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11)`
  ).bind(barcode, userId, text(p.name, 200), text(p.brand, 120), text(p.quantity, 60), text(p.ingredients, 4000),
         p.isDrink ? 1 : 0, nutrients, score, VERDICTS.has(p.verdict) ? p.verdict : null, new Date().toISOString()).run();
  return json({ saved: true });
}

function text(value, max) {
  if (value == null) return null;
  const s = String(value).trim();
  return s ? s.slice(0, max) : null;
}

export function json(data, status = 200, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store", ...headers },
  });
}
