# X12O — Data Flow and Match Lifecycle
## STEP 03 · GDD v2.0 · Baseline-1

**Status:** Proposed flow. No live endpoints or cloud resources are created.

## 1. Match lifecycle

~~~mermaid
sequenceDiagram
  participant P as Unity Client
  participant Q as Matchmaking
  participant H as Authoritative Host
  participant S as C# Simulation
  participant J as Snapshot / Journal Store
  participant A as Account / Progression
  P->>Q: Queue or private-room request
  Q->>A: Verify identity, eligibility, rating
  Q-->>P: Assignment + short-lived ticket
  P->>H: Join ticket + protocol/content versions
  H->>A: Verify ticket and loadout ownership
  A-->>H: Verified player/deck snapshot
  H->>S: Initialize match (seed, Baseline, content hash)
  loop Every 100ms
    P->>H: Sequenced intent command
    H->>H: Authenticate, order, assign tick
    H->>S: Validate and apply
    S-->>H: State changes + ordered events
    H-->>P: Events / state delta
  end
  loop Every 5 seconds
    H->>J: Snapshot + event cursor
  end
  H->>A: Verified final result + idempotency key
  A-->>H: Progression commit confirmation
  H-->>P: Final result / confirmed rewards
~~~

## 2. Command lifecycle
1. User input creates intent, not a claimed result.
2. Unity creates a typed envelope: match ID, client sequence, command type, target IDs and protocol version. Client timestamp is diagnostic only.
3. Transport sends to the match gateway.
4. Gateway derives player identity from authenticated session, checks membership, rate limits and protocol compatibility.
5. Sequencer deduplicates retries and assigns monotonic server sequence and target simulation tick.
6. Simulation validates phase, ownership, target, range, terrain, prerequisites, time gate, resource/Will availability, cooldown, active cap and queue capacity.
7. Reservation and mutation are atomic. Any failed validation means no partial mutation.
8. Accepted commands emit ordered events and state deltas; UI changes pending to confirmed.
9. Rejected commands return reason codes; tentative UI is cleared. Client cannot override server state.

## 3. Fixed-step ordering
GDD locks 10 simulation updates/second. Candidate order, to be frozen by ADR:
1. Assign sequenced commands to tick.
2. Validate and reserve.
3. Progress construction, recruitment and summons.
4. Apply production, upkeep and timed economy effects.
5. Advance movement along authored region/corridor graph.
6. Resolve targeting, combat, damage, cohesion and destruction.
7. Resolve capture/occupation and core state.
8. Resolve expirations, cleanup and Spoils eligibility.
9. Adjudicate match end, emit events and compute state hash.

A single server event sequence resolves same-time conflicts under GDD §16. Events recorded before 30:00 are applied before points adjudication. Test simultaneous defeat, capture/occupation, summon completion at region occupation and all other GDD edge cases. Client send time never determines precedence.

## 4. State replication
Use authoritative events/state deltas for routine updates plus compact snapshots. Simulation remains 10Hz; publication cadence may be lower/adaptive if timely feedback and tick semantics remain intact. Publication frequency, compression and visibility filtering require profiling.

Client state is separated into:
- Confirmed: latest server projection.
- Pending: local intents awaiting acknowledgement.
- Render: interpolation between confirmed projections.
- Local-only: camera, selection, UI, audio and preferences.

Pending UI never mutates authoritative state. Server correction always wins.

## 5. Reconnect and recovery
- Reconnect ticket is short-lived and bound to account, match and participant role.
- On reconnect, authenticate and send latest compatible snapshot plus journal events after its cursor.
- Snapshots are written every 5 seconds as GDD specifies; event journal bridges the interval.
- Server continues match simulation during one-player disconnect, subject to GDD disconnect rules.
- Host failure restores last valid snapshot and replays ordered journal. A crash may lose an uncommitted journal tail unless durable append/ack is specified; this is a high-priority ADR.
- GDD §16 specifies a 3-minute pause when both players are disconnected due to server interruption, then cancellation without ranking impact. Keep this distinct from ordinary single-player disconnect handling.

## 6. Persistence classes

**Match runtime (ephemeral but recoverable):** full simulation snapshot every 5 seconds, ordered event journal, match metadata, reconnect state and final result. Do not persist every render frame.

**Account/progression (durable):** account ID, profile, XP/level, owned card IDs and upgrade levels, saved decks, rank/MMR, season, missions, cosmetics and verified match summaries. Server-authorized, idempotent writes only.

**Analytics/diagnostics (append-oriented):** match start/end, card usage, economy curves, result cause, disconnects, errors, simulation/content versions and performance counters. Use privacy-minimized IDs.

## 7. Identity, loadout and reward
Unity authenticates through selected provider and receives a short-lived credential. Matchmaking checks account eligibility/rating. Match host verifies ticket and fetches server-trusted inventory/deck before match start. Deck constraints and ranked normalization are revalidated. At end, host records a signed/verified result with match ID, participants, final event sequence, simulation version and result hash. Progression verifies authenticity, deduplicates and grants XP/cards/rank. Client refreshes only after commit confirmation. Ad completion/rewards require server/provider verification, never a client callback alone.

## 8. Transport proposal
Start with secure WebSocket (WSS) and compact versioned messages. It is broadly supported on iOS/Android and is a sensible prototype for two players, 10Hz simulation and modest entity counts, but TCP head-of-line effects under packet loss must be measured. Commands are sequenced and deduplicated; server sends visibility-filtered deltas and important events.

Measure RTT, jitter, loss, reconnect duration, bytes/sec and server CPU. UDP/QUIC or managed real-time SDK is a fallback only if measured goals show WSS is inadequate. Never send hidden enemy information to a client.

## 9. Observability
Correlate requests with match ID, pseudonymous player ID, client/server sequence, tick, simulation build and content hash. Track command rejections by reason, tick duration/deadlines, state-hash mismatch, snapshot/replay failures, reconnect rate/duration, RTT/jitter, client frame time, memory/thermal throttling and crashes. Never log tokens, passwords, payment/ad receipts or unnecessary personal data.
