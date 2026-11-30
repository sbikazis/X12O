CREATE TABLE IF NOT EXISTS friend_challenges (
  id TEXT PRIMARY KEY,
  requester_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  addressee_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  mode TEXT NOT NULL CHECK(mode IN ('classic','dominion')),
  room_code TEXT NOT NULL UNIQUE,
  host_token TEXT NOT NULL,
  guest_token TEXT,
  status TEXT NOT NULL CHECK(status IN ('pending','accepted','declined','cancelled','expired')),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  CHECK(requester_id <> addressee_id)
);
CREATE INDEX IF NOT EXISTS idx_friend_challenges_addressee ON friend_challenges(addressee_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_friend_challenges_requester ON friend_challenges(requester_id, status, created_at DESC);
