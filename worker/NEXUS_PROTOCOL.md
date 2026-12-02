# NEXUS Online Protocol v1

NEXUS Online is a separate protocol from the legacy 12×12 protocol. The existing `/v1/rooms/*`, `/v1/matchmaking/*`, `MatchRoom`, and `MatchmakingQueue` remain unchanged.

## Endpoints

- `POST /v2/nexus/rooms` — authenticated host creates a room with two distinct force names and an optional format.
- `POST /v2/nexus/rooms/{code}/join` — authenticated rival joins and selects two distinct forces.
- `GET /v2/nexus/rooms/{code}` — retrieves a public room snapshot.
- `GET /v2/nexus/rooms/{code}/connect` — authenticated WebSocket upgrade.

Formats: `quick_rift` (1×5 min), `standard_nexus` (3×3 min), `champions_rift` (3×5 min), `endless_convergence` (untimed rounds with a 5-minute personal bank).

Force names are uppercase: `VOID`, `TIDE`, `NOVA`, `LIFE`, `CHAOS`, `CHRONOS`.

## WebSocket command envelope

Every command carries protocol version and the last observed state revision. The server derives the acting seat from the room credential, never from a client-supplied player field.

```json
{
  "protocol": 1,
  "type": "action",
  "seq": 0,
  "action": { "type": "deploy", "target": [3, -2] }
}
```

Supported base actions: `deploy`, `move`, `strike`, `fortify`, `wait`. Force commands use `type: "ability"` and an `ability` object with `force` and the relevant axial coordinates. Either player can send `type: "surrender"` at the current revision.

## Server-authoritative rules

- The room credential determines the seat.
- The server checks turn ownership, board bounds, adjacency, occupancy, connectivity, AP, Energy, force selection, cooldown and target legality.
- A command is applied to a cloned state and persisted only after validation.
- Each accepted command increments the revision exactly once.
- Both connected clients receive the same server-generated state and clock snapshot.
- Stale revisions are rejected; reconnecting clients receive the current authoritative snapshot.
- Public snapshots omit room credentials and private player identifiers.
- NEXUS uses a separate Durable Object class and migration tag; legacy Durable Objects and D1 tables are not recreated.

## Timed-match rules implemented

- The Worker owns the global round clock, personal banks, 25-second action deadline and action-timeout violations.
- A timed-out action auto-passes one AP; three violations by one player forfeit the match.
- Personal-bank expiry forfeits the match. The round buzzer takes priority if both expiries coincide.
- Quick Rift, Standard Nexus and Champion's Rift use the configured round lengths, breaks and per-player banks.
- Round transitions preserve the board and resources, reset round-scoped force effects and alternate the first player.
- Round scorecards allocate 100 points across outer Relay control, network integrity, central Relay control, tactical impact and constellation mastery; final ties use objective-based tie-breakers.
- Endless Convergence has no global round timer and uses a 5-minute personal bank.

## Release boundary

The server room, core actions, victory adjudication, surrender, timed rounds and scorecards are being built and verified as a separate protocol. The Flutter online NEXUS match screen, ranked D1 result persistence, production deployment and end-to-end live-device validation are still required before enabling the mode to players. The existing 12×12 online experience remains untouched.
