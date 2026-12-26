// Private admin dashboard at /admin: impact numbers for investors, plus a drilldown per user
// for planning store alternatives. Protected by HTTP Basic auth: any username, and the
// password is the ADMIN_TOKEN secret (set with: npx wrangler secret put ADMIN_TOKEN).

import { json } from "./api.js";
import ADMIN_HTML from "./admin.html"; // bundled as text by wrangler

const PRIVATE = { "X-Robots-Tag": "noindex, nofollow", "Cache-Control": "no-store" };

export async function handleAdmin(request, env, path) {
  if (!env.ADMIN_TOKEN) return new Response("Admin is not set up: add the ADMIN_TOKEN secret.", { status: 503, headers: PRIVATE });
  if (!(await authorised(request, env.ADMIN_TOKEN))) {
    return new Response("Sign in required.", {
      status: 401,
      headers: { ...PRIVATE, "WWW-Authenticate": 'Basic realm="ZeroJunk admin", charset="UTF-8"' },
    });
  }
  if (path === "/admin" || path === "/admin/") {
    return new Response(ADMIN_HTML, { headers: { ...PRIVATE, "Content-Type": "text/html; charset=utf-8" } });
  }
  if (!env.ANALYTICS) return json({ error: "The ANALYTICS database is not bound in wrangler.jsonc." }, 503, PRIVATE);

  const url = new URL(request.url);
  const db = env.ANALYTICS;
  const since = sinceFor(url.searchParams.get("range"));

  if (path === "/admin/api/summary") return json(await summary(db, since), 200, PRIVATE);
  if (path === "/admin/api/users") return json(await users(db, since, url.searchParams.get("q") || ""), 200, PRIVATE);
  const m = path.match(/^\/admin\/api\/users\/([0-9a-f-]{36})$/i);
  if (m) {
    const detail = await user(db, m[1].toLowerCase());
    return detail ? json(detail, 200, PRIVATE) : json({ error: "No such user." }, 404, PRIVATE);
  }
  if (path === "/admin/export/events.csv") return exportCsv(db, since, url.searchParams.get("user"));
  if (path === "/admin/export/missing.csv") return exportMissing(db, since);
  return json({ error: "Not found." }, 404, PRIVATE);
}

async function authorised(request, token) {
  const header = request.headers.get("Authorization") || "";
  if (!header.startsWith("Basic ")) return false;
  let password = "";
  try {
    const decoded = atob(header.slice(6));
    password = decoded.slice(decoded.indexOf(":") + 1);
  } catch {
    return false;
  }
  const enc = new TextEncoder();
  const [a, b] = await Promise.all([
    crypto.subtle.digest("SHA-256", enc.encode(password)),
    crypto.subtle.digest("SHA-256", enc.encode(token)),
  ]);
  return crypto.subtle.timingSafeEqual(a, b);
}

function sinceFor(range) {
  const days = { "7d": 7, "30d": 30, "90d": 90, "365d": 365 }[range];
  return days ? new Date(Date.now() - days * 86_400_000).toISOString() : "0000";
}

async function summary(db, since) {
  const [totals, verdicts, weekly, rejected, swaps, users, missing, shareTotals, shareCards, shareChannels] = await db.batch([
    db.prepare(
      `SELECT
         SUM(type = 'scan') AS scans,
         COUNT(DISTINCT CASE WHEN type = 'scan' THEN barcode END) AS products,
         SUM(type = 'bought') AS bought,
         SUM(type = 'put_back') AS putBacks,
         SUM(type = 'swap') AS swaps,
         COUNT(DISTINCT CASE WHEN type = 'not_found' THEN barcode END) AS missing,
         COUNT(DISTINCT user_id) AS activeUsers
       FROM events WHERE at >= ?1`
    ).bind(since),
    db.prepare(
      `SELECT verdict, COUNT(*) AS n FROM events WHERE type = 'bought' AND at >= ?1 GROUP BY verdict`
    ).bind(since),
    db.prepare(
      `SELECT date(at, 'weekday 0', '-6 days') AS week,
              SUM(type = 'scan') AS scans, SUM(type = 'put_back') AS putBacks, SUM(type = 'swap') AS swaps
       FROM events WHERE at >= ?1 GROUP BY week ORDER BY week`
    ).bind(since),
    db.prepare(
      `SELECT e.barcode, p.name, p.brand, p.score, p.verdict, COUNT(*) AS n, COUNT(DISTINCT e.user_id) AS people
       FROM events e LEFT JOIN products p ON p.barcode = e.barcode
       WHERE e.type = 'put_back' AND e.at >= ?1 GROUP BY e.barcode ORDER BY n DESC LIMIT 15`
    ).bind(since),
    db.prepare(
      `SELECT e.from_barcode AS fromBarcode, f.name AS fromName, f.score AS fromScore, f.verdict AS fromVerdict,
              e.barcode, t.name AS toName, t.score AS toScore, COUNT(*) AS n
       FROM events e LEFT JOIN products f ON f.barcode = e.from_barcode LEFT JOIN products t ON t.barcode = e.barcode
       WHERE e.type = 'swap' AND e.at >= ?1 GROUP BY e.from_barcode, e.barcode ORDER BY n DESC LIMIT 15`
    ).bind(since),
    db.prepare(
      `SELECT COUNT(*) AS total, SUM(email IS NOT NULL) AS withEmail, SUM(first_seen >= ?1) AS newUsers FROM users`
    ).bind(since),
    missingQuery(db, since, 200),
    db.prepare(`SELECT COUNT(*) AS shares, COUNT(DISTINCT user_id) AS sharers FROM shares WHERE at >= ?1`).bind(since),
    db.prepare(`SELECT card, COUNT(*) AS n FROM shares WHERE at >= ?1 GROUP BY card ORDER BY n DESC`).bind(since),
    db.prepare(`SELECT channel, COUNT(*) AS n FROM shares WHERE at >= ?1 GROUP BY channel ORDER BY n DESC LIMIT 12`).bind(since),
  ]);
  const sh = shareTotals.results[0] || {};

  const t = totals.results[0] || {};
  const u = users.results[0] || {};
  const byVerdict = Object.fromEntries(verdicts.results.map((r) => [r.verdict || "unknown", r.n]));
  return {
    totals: {
      scans: t.scans || 0,
      products: t.products || 0,
      bought: t.bought || 0,
      putBacks: t.putBacks || 0,
      swaps: t.swaps || 0,
      missing: t.missing || 0,
      activeUsers: t.activeUsers || 0,
      users: u.total || 0,
      newUsers: u.newUsers || 0,
      withEmail: u.withEmail || 0,
      shares: sh.shares || 0,
      sharers: sh.sharers || 0,
    },
    sharesByCard: shareCards.results,
    sharesByChannel: shareChannels.results,
    boughtByVerdict: byVerdict,
    weekly: weekly.results,
    topRejected: rejected.results,
    topSwaps: swaps.results,
    missing: missing.results,
  };
}

async function users(db, since, q) {
  const like = `%${q.trim().toLowerCase()}%`;
  const { results } = await db.prepare(
    `SELECT u.id, u.first_seen AS firstSeen, u.last_seen AS lastSeen, u.email, u.marketing_ok AS marketingOk, u.app_version AS appVersion,
            COALESCE(SUM(e.type = 'scan'), 0) AS scans,
            COALESCE(SUM(e.type = 'bought'), 0) AS bought,
            COALESCE(SUM(e.type = 'bought' AND e.verdict = 'good'), 0) AS boughtGood,
            COALESCE(SUM(e.type = 'bought' AND e.verdict IN ('bad', 'ugly')), 0) AS boughtJunk,
            COALESCE(SUM(e.type = 'put_back'), 0) AS putBacks,
            COALESCE(SUM(e.type = 'swap'), 0) AS swaps,
            (SELECT COUNT(*) FROM shares s WHERE s.user_id = u.id AND s.at >= ?1) AS shares
     FROM users u LEFT JOIN events e ON e.user_id = u.id AND e.at >= ?1
     WHERE ?2 = '%%' OR lower(u.id) LIKE ?2 OR lower(COALESCE(u.email, '')) LIKE ?2
     GROUP BY u.id ORDER BY u.last_seen DESC LIMIT 500`
  ).bind(since, like).all();
  return { users: results };
}

async function user(db, id) {
  const [profile, events, junk, rejected] = await db.batch([
    db.prepare(`SELECT id, first_seen AS firstSeen, last_seen AS lastSeen, email, email_at AS emailAt,
                       marketing_ok AS marketingOk, app_version AS appVersion FROM users WHERE id = ?1`).bind(id),
    db.prepare(
      `SELECT e.type, e.at, e.barcode, e.score, e.verdict, e.from_barcode AS fromBarcode,
              p.name, p.brand, p.quantity, p.categories, p.nova, f.name AS fromName
       FROM events e LEFT JOIN products p ON p.barcode = e.barcode LEFT JOIN products f ON f.barcode = e.from_barcode
       WHERE e.user_id = ?1 ORDER BY e.at DESC LIMIT 2000`
    ).bind(id),
    // Junk this person still buys: the products the store should find alternatives for first.
    db.prepare(
      `SELECT e.barcode, p.name, p.brand, p.quantity, p.categories, p.score, p.verdict, COUNT(*) AS n, MAX(e.at) AS lastAt
       FROM events e LEFT JOIN products p ON p.barcode = e.barcode
       WHERE e.user_id = ?1 AND e.type = 'bought' AND e.verdict IN ('bad', 'ugly')
       GROUP BY e.barcode ORDER BY n DESC, lastAt DESC LIMIT 50`
    ).bind(id),
    db.prepare(
      `SELECT e.barcode, p.name, p.brand, p.categories, p.score, p.verdict, COUNT(*) AS n,
              SUM(EXISTS (SELECT 1 FROM events s WHERE s.user_id = e.user_id AND s.type = 'swap' AND s.from_barcode = e.barcode)) > 0 AS swapped
       FROM events e LEFT JOIN products p ON p.barcode = e.barcode
       WHERE e.user_id = ?1 AND e.type = 'put_back' GROUP BY e.barcode ORDER BY n DESC LIMIT 50`
    ).bind(id),
  ]);
  if (!profile.results.length) return null;
  return { user: profile.results[0], events: events.results, junkBought: junk.results, rejected: rejected.results };
}

async function exportCsv(db, since, userId) {
  const filterUser = userId && /^[0-9a-f-]{36}$/i.test(userId) ? userId.toLowerCase() : null;
  const { results } = await db.prepare(
    `SELECT e.at, e.user_id, u.email, e.type, e.barcode, p.name, p.brand, p.quantity, e.score, e.verdict, p.nova,
            p.categories, e.from_barcode, f.name AS from_name
     FROM events e JOIN users u ON u.id = e.user_id
     LEFT JOIN products p ON p.barcode = e.barcode LEFT JOIN products f ON f.barcode = e.from_barcode
     WHERE e.at >= ?1 AND (?2 IS NULL OR e.user_id = ?2) ORDER BY e.at DESC LIMIT 100000`
  ).bind(since, filterUser).all();

  const cols = ["at", "user_id", "email", "type", "barcode", "name", "brand", "quantity", "score", "verdict", "nova", "categories", "from_barcode", "from_name"];
  const cell = (v) => {
    if (v == null) return "";
    let s = String(v);
    if (/^[=+\-@]/.test(s)) s = "'" + s; // stop spreadsheets running cell text as a formula
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const csv = [cols.join(","), ...results.map((r) => cols.map((c) => cell(r[c])).join(","))].join("\n");
  const name = filterUser ? `zerojunk-user-${filterUser.slice(0, 8)}.csv` : "zerojunk-events.csv";
  return new Response(csv, {
    headers: { ...PRIVATE, "Content-Type": "text/csv; charset=utf-8", "Content-Disposition": `attachment; filename="${name}"` },
  });
}

// Barcodes Open Food Facts didn't know. "found" means a later scan of it worked (someone added it).
function missingQuery(db, since, limit) {
  // Joined with the latest submission per barcode, so you can see what people say the product is.
  return db.prepare(
    `SELECT m.*, s.name, s.brand, s.quantity, s.ingredients, s.nutrients, s.is_drink AS isDrink, s.score, s.verdict,
            (SELECT COUNT(*) FROM submissions c WHERE c.barcode = m.barcode) AS submissions
     FROM (
       SELECT e.barcode, COUNT(*) AS n, COUNT(DISTINCT e.user_id) AS people, MIN(e.at) AS firstAt, MAX(e.at) AS lastAt,
              EXISTS (SELECT 1 FROM events x WHERE x.barcode = e.barcode AND x.type = 'scan') AS found
       FROM events e WHERE e.type = 'not_found' AND e.at >= ?1 GROUP BY e.barcode
     ) m
     LEFT JOIN submissions s ON s.id = (SELECT id FROM submissions WHERE barcode = m.barcode ORDER BY at DESC LIMIT 1)
     ORDER BY m.found ASC, m.people DESC, m.n DESC LIMIT ?2`
  ).bind(since, limit);
}

async function exportMissing(db, since) {
  const { results } = await missingQuery(db, since, 100000).all();
  const cols = ["barcode", "n", "people", "firstAt", "lastAt", "found", "submissions", "name", "brand", "quantity", "isDrink", "score", "verdict", "ingredients", "nutrients"];
  const head = "barcode,times_scanned,people,first_seen,last_seen,found_since,submissions,submitted_name,brand,quantity,is_drink,score,verdict,ingredients,nutrients_per_100g";
  const cell = (v) => {
    if (v == null) return "";
    let t = String(v);
    if (/^[=+\-@]/.test(t)) t = "'" + t;
    return /[",\n]/.test(t) ? `"${t.replace(/"/g, '""')}"` : t;
  };
  const lines = [head, ...results.map((r) => cols.map((c) => cell(c === "found" ? (r.found ? "yes" : "no") : r[c])).join(","))];
  return new Response(lines.join("\n"), {
    headers: { ...PRIVATE, "Content-Type": "text/csv; charset=utf-8", "Content-Disposition": 'attachment; filename="zerojunk-missing-products.csv"' },
  });
}
