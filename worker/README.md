# X12O Match Worker

Cloudflare Worker and Durable Objects backend for X12O. It preserves the original Classic/Arena protocol while providing a separate, versioned, server-authoritative protocol for THE NEXUS.

Production API: `https://x12o-match.pubget.workers.dev`.

## Legacy protocol — v1

The existing endpoints and Durable Object classes remain available for legacy compatibility:

- `GET /v1/health`
- `POST /v1/matchmaking/join` — joins the legacy global FIFO queue.
- `GET /v1/matchmaking/:ticket` — polls a legacy queue ticket; `DELETE` cancels it.
- `POST /v1/rooms` — creates a legacy room.
- `POST /v1/rooms/:code/join` — joins a legacy room.
- `GET /v1/rooms/:code` — reads public legacy room state.
- `GET /v1/rooms/:code/connect` — legacy WebSocket connection.
- `GET /invite/:code` — legacy shareable invite page.

The v1 room command envelope and 12×12 rules are intentionally kept separate from NEXUS. Do not send NEXUS commands to v1 endpoints.

## THE NEXUS protocol — v2

NEXUS uses a separate protocol and Durable Object class. The existing `/v1/*`, `MatchRoom` and `MatchmakingQueue` implementation and namespace IDs must remain unchanged.

- `GET /v2/nexus/health` — checks Worker, Durable Object binding and replay-table readiness.
- `POST /v2/nexus/rooms` — authenticated host creates a private room with two selected forces and an optional format.
- `POST /v2/nexus/rooms/:code/join` — authenticated rival joins and selects two forces.
- `GET /v2/nexus/rooms/:code` — reads a public room snapshot.
- `GET /v2/nexus/rooms/:code/connect` — authenticated NEXUS WebSocket connection.
- `POST /v2/nexus/matchmaking/join` — authenticated player joins the public casual queue for a selected format and force pair.
- `GET /v2/nexus/matchmaking/:ticket` — polls the player's own matchmaking ticket.
- `DELETE /v2/nexus/matchmaking/:ticket` — cancels the player's waiting ticket.
- `GET /v2/nexus/matches/:matchId/replay` — retrieves a completed match's versioned event stream and recap; only its two authenticated participants may access it.

NEXUS formats: `quick_rift` (1×5 min), `standard_nexus` (3×3 min), `champions_rift` (3×5 min), and `endless_convergence` (untimed rounds with a 5-minute personal bank).

### NEXUS WebSocket command envelope

Every command includes protocol version and the last observed state revision. The authenticated room credential determines the acting seat; clients cannot provide a player identity, board snapshot, score, clock or winner.

```json
{
  "protocol": 1,
  "type": "action",
  "seq": 0,
  "action": { "type": "deploy", "target": [3, -2] }
}
```

Supported base actions: `deploy`, `move`, `strike`, `fortify`, `wait`. Force commands use `type: "ability"` with the selected force and legal axial coordinates. Either participant may surrender.

### Server-authoritative guarantees

- The server validates turn ownership, board bounds, adjacency, occupancy, connectivity, AP, Energy, force selection, cooldowns and targets.
- Accepted commands apply to a cloned state and persist only after validation; each accepted command advances the revision exactly once.
- Both clients receive the same server-generated state and clock snapshot. Stale revisions are rejected and receive the current authoritative snapshot.
- Timed formats use server-owned round clocks, personal banks, 25-second action deadlines, timeout violations, round transitions and scorecards.
- A disconnected seat may reconnect with the same credential during the configured 45-second grace period. If that grace expires while the disconnected player owns the active turn, the server awards a disconnect forfeit.
- NEXUS match events are versioned and persisted to D1. Replay access is restricted to the two match participants.

## Production boundary

The NEXUS Worker and additive replay migration have been deployed. Health probes and replay authorization checks have passed. Public NEXUS matchmaking is casual; ranked rating changes, seasons, anti-smurf controls, competitive rewards and full abuse/AFK policy are not implemented.

Do not advertise NEXUS Online as release-ready until two independent player accounts/devices complete a full match, including reconnect, clock expiry and round transition. A healthy Worker and passing CI are not substitutes for that live-device gate.

## Local verification

```sh
npm install
npm test
npm run deploy:dry-run
```

## Deployment and cost

The Worker uses SQLite-backed Durable Objects and the existing production D1 database. Preserve all existing Durable Object namespace IDs and player/friend/history data. Use additive forward migrations only. Review Cloudflare plan allowances and cost settings before enabling paid overages.
