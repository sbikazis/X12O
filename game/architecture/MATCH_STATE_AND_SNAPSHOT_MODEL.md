# X12O — Match State and Snapshot Model
## STEP 05 · GDD v2.0 · Baseline-1

**Status: LOGICAL MODEL PROPOSAL — NOT A SERIALIZATION SCHEMA.** Conceptual inventory of authoritative state and recovery boundaries. Does not settle numeric encoding, byte format, provider, retention or migration.

## 1. State ownership

| Aggregate | Owner | Examples |
|---|---|---|
| Match | Simulation | Baseline, content hash, seed, tick, phase, outcome |
| Player-in-match | Simulation | Player ref, regions, resources, Will, deck, cooldowns, visibility |
| World map | Simulation | Region graph ref, terrain, ownership, capture/occupation |
| Building | Simulation | Definition, owner, region/slot, level, health, status, active job |
| Job/queue | Simulation | Job ID, type, progress ticks, reserved costs, state |
| Squad | Simulation | Definition, owner, region/path, health, cohesion, target, combat timers |
| Summoned entity/effect | Simulation | Definition, owner, lifecycle, duration, source card |
| Card runtime | Simulation | Definition ID, owner, availability, cooldown, active effects |
| Deterministic counters | Simulation | Next entity/event IDs and seeded random state if used |
| Session/connection | Match host | Connection status, join ticket, reconnect deadline |
| Account | Progression | Owned cards, profile, rank, XP, missions, cosmetics |
| Presentation | Unity | Camera, selection, UI, audio, animation, interpolation |

No camera transforms, clips, device data, access tokens or credentials in simulation snapshots.

## 2. Match aggregate
Conceptual fields: match identity and schema/Baseline identifiers; immutable content version/hash; deterministic seed; current simulation tick and phase; terminal result if adjudicated; both player-in-match aggregates; world aggregate; deterministic ID counters and random state; last committed event sequence included.

## 3. Player-in-match aggregate
Stable player-in-match ID and server-resolved account reference; owned region refs; five resource balances and capacity state; Will and other GDD meters; verified match deck/loadout and runtime card availability; per-card cooldown state and GDD-defined shared cooldown grouping; empire tier/core state refs; visibility/knowledge state needed for legal observations.

Do not duplicate account inventory, XP, MMR or cosmetics. Match-start loadout is verified before initialization; only match runtime state belongs here.

## 4. World aggregate
Map identity/version and immutable topology reference. Region instances keyed by RegionId with terrain, owner, capture/occupation, slots and resource-node runtime state. Buildings, squads, summoned entities, timed effects, jobs and queues keyed by stable IDs. Include every authoritative timer/counter needed to continue simulation. Static definitions are referenced by stable IDs plus pinned content hash; mutable runtime state is captured.

## 5. Snapshot consistency
A snapshot represents one consistent simulation boundary and includes full mutable match state, current tick, last included event sequence, Baseline, simulation build, content version/hash, schema version and integrity checksum. It must not mix ticks or omit an in-flight reservation/job affecting future outcomes. GDD five-second cadence remains target; durability, acknowledgement, retention and journal policy remain open.

## 6. Restore and replay
1. Load snapshot with supported schema and matching Baseline/content identity.
2. Validate integrity and referenced definition/entity IDs.
3. Restore deterministic counters and random state.
4. Load only records after included event sequence.
5. Replay according to approved deterministic model.
6. Verify state hash at recovery boundary.
7. Resume command intake only after consistency checks.

If compatible simulation/content is unavailable, fail closed into controlled recovery/update. Never silently reinterpret unknown fields or migrate gameplay state.

## 7. State hash
Canonical hash is a determinism diagnostic, not a security signature. Canonicalization defines stable entity ordering, field ordering, normalized enum/number encoding, excluded presentation/transport fields, inclusion of all future-affecting state, and versioned hash algorithm. Numeric representation and algorithm remain open; compare only identical canonicalization versions.

## 8. Projection versus snapshot
- Snapshot: complete trusted recovery state; never sent wholesale to untrusted client.
- Projection: minimal visibility-filtered client state.
- Event: immutable fact in authoritative order.
- Observation: legal AI information following player visibility.
- Account record: durable progression outside match aggregate.

These must not be conflated or exposed through one unrestricted DTO.

## 9. Deferred decisions
Snapshot serialization/compression; five-second write durability and backpressure; journal format/retention; migration across simulation versions; hash algorithm/canonical bytes; hidden-information projection policy; numeric representation and tick sub-order.

**No database schema, serializer, storage provider, replay engine or recovery code is created by STEP 05.**
