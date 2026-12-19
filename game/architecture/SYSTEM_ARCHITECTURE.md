# X12O — System Architecture
## STEP 03 · GDD v2.0 · Baseline-1

**Status:** Proposal for review. This document does not approve a hosting vendor, create cloud resources, change locked game values, or authorize implementation.

## 1. Invariants
- GDD v2.0 is the sole gameplay authority. Locked values change only through BAL and a later Baseline.
- Real-time 1v1, maximum 30:00, 16 regions, seven terrains, five resources, 60 data-defined cards, 14-card deck, 10 simulation updates/second, maximum 40 visible squads.
- Unity rendering is variable-rate; simulation is fixed-step. Camera changes and close-up cinematics never pause simulation.
- Server owns command order, legality, reservations, resources, damage, ownership, card effects, victory and results.
- One portable deterministic C# simulation is shared by headless tests, AI, offline training and authoritative match host. Unity must not contain a second rules implementation.
- Vertical slice remains 4 regions, 3 squads, 10 cards, AI, offline/no network.
- Existing Flutter/NEXUS and Cloudflare production services remain isolated and untouched.

## 2. System diagram

~~~mermaid
flowchart TB
  subgraph Client["Unity 6 Client · URP"]
    UI["UI / Input / Accessibility"]
    WORLD["3D World / Camera / Audio / VFX"]
    ADAPTER["Presentation Adapter"]
    NET["Network / Reconnect"]
    UI --> ADAPTER
    WORLD <--> ADAPTER
    ADAPTER <--> NET
  end
  subgraph Core["Portable C# Game Core"]
    SIM["Deterministic Simulation"]
    RULES["Rules / Command Validation"]
    DATA["Versioned Content Catalog"]
    AI["AI Decision Engine"]
    PROJ["Read-only State Projection"]
    DATA --> RULES
    DATA --> SIM
    RULES <--> SIM
    AI --> RULES
    SIM --> PROJ
  end
  subgraph Match["Authoritative Match Service"]
    GATE["Session / Auth Gateway"]
    ORDER["Command Sequencer"]
    HOST["Match Host / 10Hz Loop"]
    STORE["Snapshots + Event Journal"]
    GATE --> ORDER --> HOST
    HOST <--> SIM
    HOST --> STORE
  end
  subgraph Services["Platform Services · provider pending"]
    ID["Identity"]
    PROG["Progression / Inventory"]
    QUEUE["Matchmaking / Rooms"]
    TELE["Analytics / Crash Telemetry"]
  end
  NET <--> GATE
  NET <--> HOST
  ID --> GATE
  QUEUE --> GATE
  STORE --> PROG
  Client --> TELE
  Match --> TELE
~~~

## 3. Main components and responsibilities

### Unity client
Unity 6 + URP renders the Hybrid 3D world, terrain, buildings, squads, effects, three camera levels and landscape UI. It handles touch input, selection, accessibility, localization, audio and visual feedback. It translates intent into typed commands and renders authoritative projections. It may interpolate visuals but never decides damage, costs, resources, ownership, capture, card eligibility, ranking or rewards. Target: iOS first, Android after stabilization; 4GB RAM / stable 30 FPS; maximum 40 visible squads. Use shared soldier assets, LOD, pooling, instancing/batching and quality tiers.

### Portable deterministic simulation
A C# library with no UnityEngine, sockets, database, wall-clock or vendor dependencies. Owns match clock, map graph, terrain modifiers, economy, buildings, queues, squads, movement, combat, cards, Will, cooldowns, resonance, Spoils, empire/core and victory. Exposes initialize, validate/apply command, advance tick, emit events, snapshot/restore and state hash operations. Advances in 100ms steps.

### Content catalog
Versioned, schema-validated definitions for 60 cards, squads, buildings, terrain, costs, timings, prerequisites, effects and localization keys. Each match pins a content version/hash. Card data uses a bounded typed effect vocabulary; arbitrary executable scripts are prohibited. New effect types require code and tests.

### Match host / authoritative server
Authenticates participants; owns one match lifecycle; validates commands and assigns server sequence/tick; performs atomic reservations; runs the fixed-step simulation; publishes visibility-filtered updates; stores 5-second snapshots and ordered events; handles reconnect and final adjudication. Client clocks and client-reported results are never authoritative.

### Matchmaking / rooms
Finds eligible 1v1 opponents, applies ranked/private-room eligibility, assigns a match host and issues short-lived join tickets. It does not own simulation rules. Nakama or a custom equivalent remains a decision.

### Accounts / progression
Stores identity linkage, profile, level/XP, owned cards and upgrade levels, saved decks, rank/MMR, seasons, missions and cosmetics. Match-start loadouts are server-verified. Rewards are committed only after verified results and idempotently. No purchased power.

### AI
Uses the same legal observation and command interfaces as players, respects fog of war and rules, and implements Easy/Medium/Hard with the GDD's expand → pressure → decisive-action policy. Supports deterministic seeded decisions for reproducible tests. No hidden-state access or validation bypass.

### Persistence / telemetry
Match state is recoverable via snapshots and ordered journal. Durable progression is separate from transient match state. Analytics cover match start/end, cards, economy curve, result cause, connection faults and performance. Scrub credentials and personal data.

## 4. Simulation state and tick contract

A match aggregate contains match ID, Baseline/rules version, content hash, seed, tick, phase/result; two player aggregates (regions, core, empire tier, resources, Will, deck, cooldowns, visibility); world state (16-region topology, terrain, ownership/capture, buildings/queues, squads, summoned entities and effects); deterministic entity/event counters.

Candidate 100ms pipeline, to be frozen in a separate ADR:
1. Assign already sequenced commands to the tick.
2. Validate commands and reserve resources atomically.
3. Advance construction, recruitment and summons.
4. Apply production, upkeep and timed economy effects.
5. Advance movement on the authored region/corridor graph.
6. Resolve targeting, combat, damage, cohesion and destruction.
7. Resolve capture, occupation, core state and victory.
8. Expire effects, clean entities and evaluate Spoils.
9. Emit ordered events and compute state hash.

The server event sequence resolves same-time conflicts in accordance with GDD §16. Events recorded before 30:00 are applied before points adjudication. The precise subsystem order, arithmetic scale, rounding and overflow policy are approval-gated.

Determinism requires fixed 100ms ticks, stable entity iteration, explicit tie-breakers, deterministic seeded randomness only where allowed, canonical serialization and state hashes. Evaluate integer-scaled or fixed-point authoritative arithmetic; do not use floats for authoritative decisions. Unity floats are presentation-only and never feed back into simulation. Identical initial state + ordered commands + content version must reproduce identical hashes.

## 5. Gameplay subsystem design

- **Map:** fixed graph with stable IDs for 16 regions (six per side, four shared middle), authored corridor lengths, terrain, slots, resource nodes, visibility and ownership. Never infer topology from mesh colliders. Validate mirror symmetry and connectivity.
- **Terrain:** seven typed definitions supply production, movement, vision, defense, farming, fortification and crystal-node modifiers.
- **Economy/buildings:** one global inventory per player; production from active buildings × terrain/upgrade modifiers; enforce resource caps, storage, upkeep and starvation. Buildings own health, armor, level, active/disabled/destroyed/occupied state, slots and jobs. Reservations are all-or-nothing; occupation/destruction cancellation follows GDD.
- **Squads/combat:** one squad is one simulation entity and six visual soldiers. Store owner, archetype, path, health, cohesion, target, combat cooldowns and damage attribution. Combat deterministically resolves range, terrain, armor, damage, cohesion and death. Visual soldiers are never separate networked units.
- **Cards:** six families, all 60 IDs, Will, cooldown, resonance, tier gate, hostile flag, Spoils eligibility, active cap, conditions, timings, additional costs and typed effects. Centralize stacking and damage caps. Enforce unlock times, 14-card deck, no draw/randomness, reservation, cancellation and Spoils rules.
- **Empire/victory:** tier progression, core health/collapse/recovery, region ownership/occupation, 30:00 points and simultaneous-defeat draw are simulation state and deterministic test scenarios.

## 6. Proposed repository layout

~~~text
game/architecture/                 architecture and ADRs
simulation/X12O.Simulation/         portable C# rules and state
simulation/X12O.Content/            schemas and catalog validation
simulation/X12O.Simulation.Tests/   headless tests
simulation/X12O.AI/                 AI and self-play
unity/X12O/                         Unity 6 project and presentation
server/X12O.MatchServer/            authoritative match host
server/X12O.MatchServer.Tests/      protocol and integration tests
services/                           only after provider approval
~~~

This layout is proposed, not created. Keep legacy root Flutter and worker/ unchanged.

## 7. Delivery gates
Approve architecture ADRs and determinism contract; build headless economy/combat model and golden vectors; implement the offline 4-region vertical slice; validate fun with real players before final art; expand to all 16 regions/60 cards; then integrate server, matchmaking, reconnect and snapshots; profile iOS first, then Android.

No paid resources, deployments, Firebase project, Nakama instance, Cloudflare changes, Unity project, gameplay code or database migration are created by STEP 03. No NEXUS logic is reused.
