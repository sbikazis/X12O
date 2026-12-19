# X12O — Authoritative Event Catalogue
## STEP 05 · GDD v2.0 · Baseline-1

**Status: PROPOSED EVENT TAXONOMY — NOT A FINAL WIRE SCHEMA.** Events are facts already committed by authoritative simulation, not client claims.

## 1. Shared event envelope
Conceptual fields: eventId, matchId, serverSequence, simulationTick, eventType, eventSchemaVersion, causationCommandId (when applicable), correlationId and typed payload. No wall-clock timestamp decides gameplay order.

## 2. Event families

| Family | Example event types | Purpose |
|---|---|---|
| Match lifecycle | MatchStarted, MatchEnded, MatchDrawn | Start and terminal outcome |
| Command | CommandAccepted, CommandRejected | Command outcome |
| Economy | ResourcesReserved, ResourcesSpent, ResourcesRefunded, ProductionApplied, UpkeepCharged | Resource ledger |
| Buildings | BuildingConstructionStarted, BuildingCompleted, BuildingUpgraded, BuildingDisabled, BuildingDestroyed, BuildingOccupied | Facility lifecycle |
| Recruitment | RecruitmentQueued, SquadRecruited, RecruitmentCancelled | Queue lifecycle |
| Squads | SquadMoved, SquadTargetChanged, SquadDestroyed, SquadCaptured | Army lifecycle |
| Combat | AttackResolved, DamageApplied, CohesionChanged, CombatantDefeated | Combat outcomes |
| Cards | CardPlayAccepted, CardActivated, CardPlayRejected, CardEffectResolved, CardCooldownStarted, CardCooldownCompleted | Card lifecycle |
| Map control | RegionCaptureStarted, RegionCaptured, RegionOwnershipChanged, OccupationStarted, OccupationEnded | Region control |
| Empire/core | EmpireTierChanged, CoreDamaged, CoreCollapsed, CoreRecoveryStarted, CoreRestored | Empire/core state |
| Special systems | WillChanged, ResonanceChanged, SpoilsAwarded, TimedEffectApplied, TimedEffectExpired | GDD special systems |
| Recovery | SnapshotCommitted, MatchResumed, ResyncIssued | Recovery lifecycle |

Names are illustrative and must be reconciled with exact GDD vocabulary before implementation. Add events only for meaningful state transitions or externally relevant facts.

## 3. Event invariants
- Append-only facts; corrections use later compensating events, never silent edits.
- One authoritative sequence orders committed events in a match.
- Payloads contain minimum consumer facts, not mutable internal objects.
- Visibility filtering occurs before delivery; full journal access is restricted.
- Duplicate delivery is expected; consumers deduplicate by eventId or matchId+serverSequence.
- Consumers tolerate reconnect/replay without double-applying progression.
- Presentation effects never feed back into simulation.
- A command may produce zero, one or many events.
- Rejection is an outcome, not a state mutation.

## 4. Ordering and causality
serverSequence is total authoritative order. simulationTick groups events in a 100ms update but does not resolve within-tick ordering; ADR-003 owns that decision. causationCommandId links player-triggered facts; autonomous economy/timer events may have no command. Terminal event is emitted once and terminal result is immutable.

## 5. Projections and delivery
Host may publish initial visibility-filtered projection, ordered event batches, periodic/requested deltas and resync snapshot references. Clients apply events only with sequence continuity; on a gap, request resync. Interpolation is visual only.

## 6. Journal and progression
Snapshot/event-journal durability and retention remain ADR-007. Snapshot records last included event sequence. Recovery restores snapshot and replays only later committed inputs/events without duplication. Progression consumes one verified terminal result with idempotency key; it does not grant rewards from individual combat events. Analytics is separate and cannot mutate match state.

## 7. Before implementation
Finalize names/payloads with requirement traceability; define visibility per event; decide journal durability/retention; freeze tick order/tie-breaks; define schema evolution/replay compatibility; specify delivery guarantees.

**No event publisher, journal, snapshot store, DTO or endpoint is created by this document.**
