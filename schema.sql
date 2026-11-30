-- Modern National Tech fleet check-in database (Cloudflare D1 / SQLite)
-- Paste this whole file into the D1 console once (Cloudflare dashboard > Storage & Databases > D1 > fleet > Console).
-- All times are stored in UTC as ISO 8601 text; the apps show them in Oman time (UTC+4).

CREATE TABLE IF NOT EXISTS drivers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  mobile TEXT NOT NULL UNIQUE,          -- digits only, e.g. 96891234567
  pin_hash TEXT NOT NULL,
  pin_salt TEXT NOT NULL,
  active INTEGER NOT NULL DEFAULT 1,
  default_truck_id INTEGER,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS trucks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  plate TEXT NOT NULL UNIQUE,           -- e.g. 1234 AB
  label TEXT,                           -- e.g. T5 or trailer details
  active INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS sectors (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  load_pt TEXT NOT NULL,
  border_pt TEXT,                       -- empty = no border on this route
  unload_pt TEXT NOT NULL,
  active INTEGER NOT NULL DEFAULT 1,
  sort INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS sessions (
  token TEXT PRIMARY KEY,               -- SHA-256 of the cookie value
  kind TEXT NOT NULL,                   -- 'driver' or 'admin'
  driver_id INTEGER,
  expires_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS login_fails (
  key TEXT PRIMARY KEY,                 -- mobile number or 'admin'
  count INTEGER NOT NULL,
  locked_until TEXT
);

CREATE TABLE IF NOT EXISTS convoys (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sector_id INTEGER NOT NULL,
  code TEXT NOT NULL,                   -- short name shown to drivers, e.g. "29 Nov · Ali"
  created_by INTEGER,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS trips (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sector_id INTEGER NOT NULL,
  convoy_id INTEGER,
  driver_id INTEGER NOT NULL,
  truck_id INTEGER NOT NULL,
  obd TEXT,
  load_mt REAL,                         -- net loaded quantity from weighbridge
  pod_ref TEXT,                         -- delivery note / POD number
  notes TEXT,
  status TEXT NOT NULL DEFAULT 'open',  -- open | done | cancelled
  approved INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  closed_at TEXT
);
CREATE INDEX IF NOT EXISTS trips_driver ON trips(driver_id, status);
CREATE INDEX IF NOT EXISTS trips_created ON trips(created_at);

-- One row per stage per trip.
-- e1 reported at loading point, e2 loaded, e3 at border, e4 cleared border,
-- e5 reported at offloading point, e6 offloaded, e7 back at base (optional)
CREATE TABLE IF NOT EXISTS events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  trip_id INTEGER NOT NULL,
  stage TEXT NOT NULL,
  at TEXT NOT NULL,                     -- the time that counts
  received_at TEXT NOT NULL,            -- when the server got it
  source TEXT NOT NULL,                 -- live | offline | convoy | admin
  lat REAL, lng REAL, acc REAL,
  by_driver_id INTEGER,
  edited_from TEXT,                     -- previous time if the admin corrected it
  UNIQUE(trip_id, stage)
);

CREATE TABLE IF NOT EXISTS files (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  trip_id INTEGER NOT NULL,
  kind TEXT NOT NULL,                   -- weighbridge | pod | other
  r2_key TEXT NOT NULL,
  mime TEXT,
  size INTEGER,
  uploaded_by INTEGER,
  at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS files_trip ON files(trip_id);

CREATE TABLE IF NOT EXISTS audit (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  who TEXT NOT NULL,
  action TEXT NOT NULL,
  detail TEXT
);

-- Your two sectors. Edit the border names in the admin panel.
INSERT INTO sectors (name, load_pt, border_pt, unload_pt, sort)
SELECT 'Sohar to Al Ain', 'Jindal, Sohar', 'Oman–UAE border', 'Al Ain', 1
WHERE NOT EXISTS (SELECT 1 FROM sectors WHERE name = 'Sohar to Al Ain');

INSERT INTO sectors (name, load_pt, border_pt, unload_pt, sort)
SELECT 'Sohar Port to Ras Al Khaimah Port', 'Sohar Port', 'Oman–UAE border', 'Ras Al Khaimah Port', 2
WHERE NOT EXISTS (SELECT 1 FROM sectors WHERE name = 'Sohar Port to Ras Al Khaimah Port');
