PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS nexus_matches (
  id TEXT PRIMARY KEY,
  format TEXT NOT NULL CHECK(format IN ('quick_rift','standard_nexus','champions_rift','endless_convergence')),
  status TEXT NOT NULL CHECK(status IN ('finished','abandoned')),
  player_a TEXT NOT NULL REFERENCES players(id),
  player_b TEXT NOT NULL REFERENCES players(id),
  score_a REAL NOT NULL DEFAULT 0,
  score_b REAL NOT NULL DEFAULT 0,
  winner TEXT CHECK(winner IN ('A','B','draw') OR winner IS NULL),
  finish_reason TEXT NOT NULL,
  round_count INTEGER NOT NULL DEFAULT 0,
  action_count INTEGER NOT NULL DEFAULT 0,
  scorecards_json TEXT NOT NULL DEFAULT '[]',
  started_at INTEGER NOT NULL,
  finished_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS nexus_player_match_stats (
  player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  match_id TEXT NOT NULL REFERENCES nexus_matches(id) ON DELETE CASCADE,
  seat TEXT NOT NULL CHECK(seat IN ('A','B')),
  result TEXT NOT NULL CHECK(result IN ('win','loss','draw')),
  points REAL NOT NULL DEFAULT 0,
  PRIMARY KEY(player_id, match_id)
);

CREATE INDEX IF NOT EXISTS idx_nexus_matches_finished ON nexus_matches(finished_at DESC);
CREATE INDEX IF NOT EXISTS idx_nexus_player_stats_player ON nexus_player_match_stats(player_id, match_id);
