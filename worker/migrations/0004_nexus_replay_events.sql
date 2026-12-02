PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS nexus_match_events (
  match_id TEXT NOT NULL REFERENCES nexus_matches(id) ON DELETE CASCADE,
  sequence INTEGER NOT NULL,
  event_id TEXT NOT NULL UNIQUE,
  schema_version INTEGER NOT NULL DEFAULT 1,
  event_type TEXT NOT NULL,
  actor TEXT CHECK(actor IN ('A','B') OR actor IS NULL),
  state_revision INTEGER NOT NULL DEFAULT 0,
  occurred_at INTEGER NOT NULL,
  payload_json TEXT NOT NULL DEFAULT '{}',
  PRIMARY KEY(match_id, sequence)
);

CREATE INDEX IF NOT EXISTS idx_nexus_match_events_order
  ON nexus_match_events(match_id, sequence);
