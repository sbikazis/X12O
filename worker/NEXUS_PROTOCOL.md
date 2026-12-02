# NEXUS Online Protocol v1

NEXUS Online is a separate protocol from the legacy 12×12 protocol. The existing `/v1/rooms/*`, `/v1/matchmaking/*`, `MatchRoom`, and `MatchmakingQueue` remain unchanged.

## Endpoints

- `POST /v2/nexus/rooms` — authenticated host creates a room with two distinct force names and an optional format.
- `POST /v2/nexus/rooms/{code}/join` — authenticated rival joins and selects two distinct forces.
- `GET /v2/nexus/rooms/{code}` — retrieves a public room snapshot.
- `GET /v2/nexus/health` — reports Worker, Durable Object binding and NEXUS history/replay-table readiness.
- `GET /v2/nexus/matches/{matchId}/replay` — returns the versioned event stream and match recap; only the two authenticated match participants may read it.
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
- Stale revisions are rejected and the affected socket immediately receives the current authoritative snapshot; reconnecting clients also receive the latest state.
- Socket closure records a seat-specific disconnect timestamp. The match format supplies a 45-second reconnect grace; reconnecting with the same seat credential clears the pending deadline. If the grace expires while that seat owns the turn, the server records a `disconnect_forfeit` result. The authoritative match clock continues running.
- Public snapshots omit room credentials and private player identifiers.
- NEXUS uses a separate Durable Object class and declarative export; legacy Durable Object namespaces and D1 tables are preserved.

## Timed-match rules implemented

- The Worker owns the global round clock, personal banks, 25-second action deadline and action-timeout violations.
- A timed-out action auto-passes one AP; three violations by one player forfeit the match.
- Personal-bank expiry forfeits the match. The round buzzer takes priority if both expiries coincide.
- Quick Rift, Standard Nexus and Champion's Rift use the configured round lengths, breaks and per-player banks.
- Round transitions preserve the board and resources, reset round-scoped force effects and alternate the first player.
- Round scorecards allocate 100 points across outer Relay control, network integrity, central Relay control, tactical impact and constellation mastery; final ties use objective-based tie-breakers.
- Endless Convergence has no global round timer and uses a 5-minute personal bank.

## Current release boundary

Implemented in the repository:
- Separate versioned NEXUS room API and NexusRoom Durable Object; the legacy /v1 room protocol and its Durable Object classes are preserved.
- Private-room create/join, two-force selection per player, server-owned actions and clocks, reconnect snapshots, surrender, and round adjudication.
- Flutter private-room lobby and online match screen, with server snapshots as the only source of truth for board state.
- Additive D1 migrations for NEXUS match history and ordered replay events; idempotent result/event persistence and inclusion of replay availability in authenticated player history.
- Versioned event stream for match start, actions, abilities, disconnect/reconnect, timeouts, round scorecards and final result. Replay events are persisted when the match finishes.
- Participant-only replay API and Flutter board playback with step, scrub, autoplay and an event timeline.
- Worker smoke coverage for authenticated room creation/joining, WebSocket state synchronization, disconnect/reconnect recovery, stale-command rejection, surrender, replay persistence and participant-only replay access.

Production infrastructure status (2026-12-02):
- Worker version `951c95d6-42b1-41b8-a59e-7691d9ca66be` is deployed at 100% traffic. The NEXUS and legacy health endpoints both return `status: ok`; unauthenticated replay access returns HTTP 401.
- The additive NEXUS match-history and replay-event tables are present in the existing production database; replay event-table readiness is included in the health probe.
- The new `NexusRoom` SQLite Durable Object namespace is provisioned separately; the existing `MatchRoom` and `MatchmakingQueue` namespace IDs remain unchanged.

Replay limitation: only completed matches created after the event-log deployment have replay data; legacy NEXUS history entries remain viewable as results but do not show a replay button.

Still not ready for a public release:
- Live-device validation across two independent player accounts, reconnect during a real match, clock expiry and round transition is still required.
- Public matchmaking for NEXUS is not implemented in this phase; NEXUS currently uses private room codes. Legacy matchmaking remains available for legacy modes.
- Email/Google account identity and ranked anti-abuse policy are separate account-system work; this protocol authenticates through the current player token.

Do not advertise NEXUS Online as production-ready until the two-device validation passes.
