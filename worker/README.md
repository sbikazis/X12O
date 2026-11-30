# X12O Match Worker

Global random matchmaking and private invite-code matches for X12O, backed by Cloudflare Durable Objects.

Production API: `https://x12o-match.pubget.workers.dev`. The Flutter client uses this endpoint by default; override it with `--dart-define=X12O_MATCH_API=https://your-worker.example` for another deployment.

## API

- `GET /v1/health`
- `POST /v1/matchmaking/join` with `{"name":"Player","mode":"classic"}` joins the global FIFO queue.
- `GET /v1/matchmaking/:ticket` polls until a rival is found; `DELETE` cancels a waiting ticket.
- `POST /v1/rooms` with `{"name":"Player"}` creates a room and returns an 8-character code plus a private seat credential.
- `POST /v1/rooms/:code/join` with `{"name":"Rival"}` claims the second seat.
- `GET /v1/rooms/:code` returns public room state.
- `GET /v1/rooms/:code/connect` upgrades to WebSocket; send the seat credential as `Authorization: Bearer <token>`.
- `GET /invite/:code` displays a shareable invite page.

WebSocket client command:

```json
{"type":"place","seq":0,"cell":65}
```

The server derives the actor from the authenticated seat. Clients cannot submit scores, turns, winners, or board snapshots. Every command is checked against the current revision and persisted before broadcasting.

Rooms expire after 24 hours. Disconnecting does not forfeit a seat; the same credential can reconnect.

## Local verification

```sh
npm install
npm test
npm run deploy:dry-run
```

## Deployment

The worker uses the SQLite-backed Durable Objects migration configured in `wrangler.jsonc`. It is designed for the Workers Free plan's published Durable Objects allowances; usage beyond free limits can fail until the next daily reset. Do not enable paid overages without reviewing cost settings.
