-- ZeroJunk impact analytics (Cloudflare D1).
-- Create once:  npx wrangler d1 execute zerojunk-analytics --remote --file=server/schema.sql
-- Only installs that said yes to "Share stats" in the app ever send data.

-- One row per app install. The id is a random UUID made on the phone; no name, no device id.
CREATE TABLE IF NOT EXISTS users (
  id            TEXT PRIMARY KEY,
  first_seen    TEXT NOT NULL,          -- ISO 8601, UTC
  last_seen     TEXT NOT NULL,
  app_version   TEXT,
  email         TEXT,                   -- only if the user typed it in "Better picks for you"
  email_at      TEXT,                   -- when they gave it (proof of consent)
  marketing_ok  INTEGER NOT NULL DEFAULT 0
);

-- Latest known details of each product anyone scanned (from Open Food Facts).
CREATE TABLE IF NOT EXISTS products (
  barcode     TEXT PRIMARY KEY,
  name        TEXT,
  brand       TEXT,
  quantity    TEXT,
  categories  TEXT,                     -- JSON array of Open Food Facts category tags
  nova        INTEGER,
  score       INTEGER,
  verdict     TEXT,                     -- good | bad | ugly
  updated_at  TEXT NOT NULL
);

-- What people did. type:
--   scan      a product result was shown
--   bought    the user tapped Bought
--   put_back  the user tapped Put back on a Bad or Ugly product (a rejection)
--   swap      a Good product bought within 30 minutes of putting back a Bad/Ugly one
--             in a shared food category; from_barcode is the product it replaced
--   not_found the barcode isn't in Open Food Facts yet (a product to add to the database)
CREATE TABLE IF NOT EXISTS events (
  id            TEXT PRIMARY KEY,       -- UUID made on the phone, so retries never double-count
  user_id       TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type          TEXT NOT NULL,
  barcode       TEXT NOT NULL,
  score         INTEGER,
  verdict       TEXT,
  from_barcode  TEXT,
  at            TEXT NOT NULL           -- when it happened on the phone, ISO 8601 UTC
);

CREATE INDEX IF NOT EXISTS events_user_at ON events (user_id, at);
CREATE INDEX IF NOT EXISTS events_type_at ON events (type, at);
CREATE INDEX IF NOT EXISTS events_barcode ON events (barcode);

-- Products people added from label photos because Open Food Facts didn't have them.
-- Text only (never photos). user_id is set only if that person shares stats.
CREATE TABLE IF NOT EXISTS submissions (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  barcode      TEXT NOT NULL,
  user_id      TEXT,
  name         TEXT,
  brand        TEXT,
  quantity     TEXT,
  ingredients  TEXT,
  is_drink     INTEGER NOT NULL DEFAULT 0,
  nutrients    TEXT,                    -- JSON: energyKcal, sugars, saturatedFat, salt, fiber, protein (per 100 g/ml)
  score        INTEGER,
  verdict      TEXT,
  at           TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS submissions_barcode ON submissions (barcode, at);

-- Share cards people actually sent from the share sheet (cancelled shares aren't counted).
--   card     warn (a Bad/Ugly result) | recommend (a Good result) | swap | month (monthly recap)
--   channel  where it went: whatsapp, messages, instagram, save_image, copy, mail, … or other
-- barcode is empty for month cards; from_barcode is the put-back product for swap cards.
CREATE TABLE IF NOT EXISTS shares (
  id            TEXT PRIMARY KEY,
  user_id       TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  card          TEXT NOT NULL,
  channel       TEXT,
  barcode       TEXT,
  from_barcode  TEXT,
  score         INTEGER,
  verdict       TEXT,
  at            TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS shares_at ON shares (at);
CREATE INDEX IF NOT EXISTS shares_user ON shares (user_id, at);
