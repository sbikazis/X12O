# X12O — Shared Contracts Architecture
## STEP 05 · GDD v2.0 · Baseline-1

**Status: DESIGN PROPOSAL — NOT APPROVED OR IMPLEMENTED.** Defines logical contracts between Unity, the authoritative match host, portable simulation, AI and content tools. It does not select JSON/Protocol Buffers, transport, hosting, numeric representation, tick sub-order or a server vendor.

## 1. Goals
- One authoritative interpretation of commands, events, observations and snapshots.
- Language-neutral boundaries for Unity and future services.
- Typed, explicit, versioned data; stable IDs; unambiguous units and ownership.
- Safe retries, reconnect, replay, compatibility checks and deterministic testing.
- No duplicate gameplay rules in Unity, transport handlers or account services.

Non-goals: changing GDD gameplay values, selecting wire encoding/transport, exposing mutable simulation internals, or creating projects, schemas, endpoints or runtime code in this step.

## 2. Contract families

| Family | Direction | Purpose |
|---|---|---|
| Session handshake | Client ↔ Match host | Verify participant, match and compatibility |
| Client commands | Client → Match host | Express player intent |
| Command acknowledgements | Host → Client | Accepted or rejected status |
| Match events | Host → Client / journal | Immutable authoritative facts |
| State projections | Host → Client | Visibility-filtered current state |
| AI observations | Simulation → AI | Legal information available to player |
| AI commands | AI → command boundary | Same rules as human commands |
| Match snapshots | Host ↔ storage | Recover exact simulation state |
| Content manifest | Content → match host | Pin definitions and hashes |
| Match result | Host → progression | Verified terminal result |

## 3. Trust boundaries
- Client payloads are untrusted requests. Identity is derived from authenticated session, never trusted from command body.
- Match host assigns authoritative sequence and tick. Client timestamps are diagnostic only.
- Simulation decides legality, costs, reservations, damage, ownership, capture, card effects, victory and result.
- Client projections are read-only and visibility-filtered. Hidden state must not leak through IDs, counts, errors or snapshots.
- Progression accepts only verified, idempotent match results.
- Content is immutable for a match and pinned by version and cryptographic hash.

## 4. Common envelope concepts
Where relevant, messages carry contractVersion, messageId, matchId, baselineId, contentHash, serverSequence, simulationTick and correlationId. These are conceptual fields, not a finalized universal envelope; each message family defines its own required fields. Host sequence/tick are authoritative; client wall-clock time is not.

## 5. Identifier and unit conventions
- IDs are opaque stable strings at language boundaries, never array positions or display names.
- Distinguish PlayerId, MatchId, RegionId, SquadId, BuildingId, CardDefinitionId, EntityId, JobId and EventId.
- Definition IDs are stable; renaming display text does not change identity.
- Time uses integer simulation ticks or explicitly named milliseconds/seconds.
- Distances, rates, health, costs and percentages require explicit units/scales.
- Authoritative numeric encoding is deferred to ADR-002; do not assume floating point is safe.
- Enum values are stable identifiers, not localized labels or ordinal values.

## 6. Command lifecycle
1. Client creates intent with unique command ID and expected match context.
2. Host authenticates and derives player identity.
3. Host deduplicates, sequences and assigns a simulation tick.
4. Simulation validates the complete command.
5. Reservation and mutation are atomic: all succeed or none do.
6. Host returns acknowledgement and publishes events/projections.
7. Retry with same idempotency identity never applies twice.

Tick assignment window and same-tick ordering remain ADR decisions.

## 7. Compatibility handshake
Compare protocol contract version/range, client build compatibility, simulation build ID, Baseline ID, content catalog version/hash and supported feature flags if needed. Unsupported commands, events, snapshots or content must never be silently reinterpreted. Incompatible clients receive a stable safe error or update requirement.

## 8. Change governance
- Contract changes do not amend gameplay rules.
- Gameplay fields trace to owning GDD requirements.
- Additive optional fields are compatible only if old consumers safely ignore them.
- Removing/renaming fields, changing meaning/units, enum reinterpretation or changing requiredness is breaking.
- Breaking changes require major contract version and compatibility fixtures.
- Snapshot migration is separate and requires explicit policy.
- No arbitrary executable code/scripts in payloads or content.

## 9. Deferred decisions

| Decision | Status |
|---|---|
| JSON Schema/JSON vs Protocol Buffers | Open |
| WebSocket/WSS vs alternative transport | Open; benchmark/security review |
| Authoritative arithmetic | Open; ADR-002 |
| Tick sub-order and tie-breakers | Open; ADR-003 |
| Server runtime/hosting | Open; ADR-001 |
| Snapshot encoding, retention and journal durability | Open; ADR-007 |

**STEP 05 outcome:** logical contract architecture documented. No executable schemas, code, projects, endpoints, databases or cloud resources created.
