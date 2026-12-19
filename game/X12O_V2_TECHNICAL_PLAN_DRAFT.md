# X12O v2.0 — Technical Architecture & Delivery Plan (Draft)

- **Status:** Proposed technical plan — awaiting owner approval before game-code implementation.
- **Design authority:** GDD v2.0 · Baseline-1. This document proposes implementation choices; it does not change game rules or locked values.
- **Repository audit:** [X12O_V2_REPOSITORY_AUDIT.md](X12O_V2_REPOSITORY_AUDIT.md)
- **Date:** 2026-12-19

## 1. Technical objectives

1. Implement the approved Baseline-1 rules without inheriting NEXUS gameplay assumptions.
2. Keep the simulation deterministic and independent of Unity rendering.
3. Make the server the only authority for resources, damage, ownership, command order, match clock, and results.
4. Reuse one C# simulation library on the Unity client and the authoritative server wherever practical.
5. Reach the GDD's first vertical-slice gate before investing in final 3D art.
6. Preserve the old Flutter/NEXUS application until the new project is independently buildable and tested.

## 2. Proposed repository layout

Keep the current root Flutter project and Worker in place during the migration. Add the Unity project in a separate directory:

```text
/
├── game/                         # GDD, BAL, audits, technical docs
├── legacy-nexus/                  # optional future archival move; do not move now
├── unity/
│   ├── X12O/                      # Unity 6 project (URP)
│   │   ├── Assets/
│   │   ├── Packages/
│   │   └── ProjectSettings/
│   └── ...
├── simulation/
│   ├── X12O.Simulation/            # pure C# deterministic rules/state
│   ├── X12O.Simulation.Tests/      # unit/property/replay tests
│   └── X12O.Simulation.Tools/      # headless simulation and balance runs
├── server/
│   ├── X12O.MatchServer/           # proposed .NET authoritative match host
│   └── X12O.MatchServer.Tests/
└── ...
```

This is a proposed layout, not a request to create all folders immediately. The existing Flutter root remains untouched until a separate migration/archival decision.

## 3. Proposed runtime architecture

### 3.1 Unity client

Responsibilities:
- Unity 6 + URP presentation, camera, input, animation, VFX, audio, UI, and asset loading.
- Local copy of the deterministic C# simulation for prediction, previews, replay, and immediate feedback where safe.
- Send player commands to the authoritative match service.
- Display authoritative snapshots/events and interpolate visual movement between simulation states.

The client must never be trusted to decide final damage, resource balances, territory ownership, victory, or reward grants.

### 3.2 Shared deterministic simulation

A pure C# library with no dependency on `UnityEngine`.

Initial modules:
- Core primitives, IDs, deterministic random policy (avoid randomness where GDD says none), fixed-point/integer math.
- World map: 16 regions, terrain, adjacency, ownership, capture timers.
- Economy: five resources, production, storage, upkeep, shortages.
- Buildings: construction queues, levels, damage, disablement, repair, capture, destruction.
- Squads: unit definitions, movement, formation/facing, cohesion, supply, experience.
- Combat: deterministic damage, counters, terrain, facing, shields/bonuses.
- Cards: data-driven definitions, legality, Will cost, cooldown, resonance, effects, summon limits, spoils.
- Empire progression, Core/capital state, victory and timeout scoring.
- Command validation and canonical event application.
- Snapshot serialization and deterministic state hashing.

Use integer or fixed-point representations for simulation-critical values where possible. Do not depend on frame delta time, Unity physics, unordered collection iteration, or platform-dependent floating-point behavior for authoritative outcomes.

### 3.3 Authoritative match server — recommended proposal

**Recommendation:** run the shared C# simulation in a small dedicated .NET server process. The server owns the 10 Hz simulation tick, validates ordered commands, commits state, emits events, and writes a recoverable snapshot every 5 seconds.

Why this is proposed:
- Baseline-1 explicitly requires a deterministic C# simulation shared by client and server.
- Nakama's documented embedded server runtimes are Go, JavaScript/TypeScript, and Lua, not C#. Nakama supports authoritative matches and fixed tick rates, but running the same C# library inside its embedded runtime is not a documented direct option.
- A separate .NET host avoids maintaining a second gameplay-rules implementation in Go/JavaScript merely to fit the backend runtime.

Nakama can still be evaluated for matchmaking, presence, parties, and room discovery. It would hand matched players to the .NET match server; it would not decide the game state.

Alternative to evaluate before approval: implement the authoritative simulation directly in a supported Nakama runtime and maintain strict cross-language parity against the C# client library. This may reduce services but increases duplicated implementation and parity risk.

### 3.4 Accounts, collections, and progression

Proposed responsibility split, aligned with the GDD:
- Firebase Auth: player identity and sign-in.
- Firestore: account-owned collection, saved decks, progression, missions, and non-match profile data.
- Cloud Functions: trusted progression/reward operations and server-side verification.
- Matchmaking service: find opponents and coordinate match creation.
- .NET Match Server: live match state and match result authority.

No match-critical resource or combat decision should rely on Firestore writes per simulation tick. Persist match summaries and recovery snapshots through a dedicated server persistence path.

The exact identity bridge between Firebase and Nakama/.NET must be designed and security-reviewed before implementation.

## 4. Match protocol proposal

### Client-to-server command envelope

Every command should contain:
- Protocol version.
- Match ID and authenticated player identity (identity derived/verified by server, not trusted from payload).
- Monotonic client sequence number.
- Command type and typed payload.
- Client send timestamp for diagnostics only.

Server validation must check:
- Player is a participant and match is active.
- Sequence is valid and command is not duplicated or stale.
- Command is legal in the current authoritative state.
- Resources, Will, cooldowns, target, range, ownership, building/region conditions, and timing are valid.
- Command is applied in one canonical order; resource reservation and state mutation are atomic.

### Server-to-client messages

- Authoritative state revision and simulation tick.
- Accepted/rejected command result with stable error code.
- Ordered gameplay events.
- Periodic compact snapshots.
- Match-end result and reason.

### Recovery

- Snapshot every 5 seconds as specified in the GDD.
- Append ordered events between snapshots.
- On reconnect, authenticate the player, verify match membership, load the latest snapshot, replay later events, and resume from the canonical tick.
- Reject stale commands after reconnect and return the current revision.

## 5. Data-driven content

Keep game content outside rule code:
- Terrain definitions.
- Region/map layout.
- Building definitions and level values.
- Squad/unit definitions.
- Card definitions and typed effect parameters.

Create a schema validator and content tests so invalid IDs, missing fields, invalid references, duplicate card IDs, impossible costs, or unknown effect types fail CI.

The GDD's 60 cards must be represented as structured content and tested against the exact approved card register. Do not silently invent card behavior where a card entry is underspecified; log a design clarification.

## 6. Testing strategy

### Simulation tests
- Unit tests for every formula and rule.
- Boundary tests for capture, capital/Core defeat, timers, upkeep, cooldown, card legality, and simultaneous events.
- Determinism tests: same initial state + same ordered commands = identical state hash.
- Replay tests: snapshot + event stream reconstructs the same state.
- Property tests for resource conservation/limits, ownership invariants, valid state transitions, and no double-spend.
- Regression vectors generated from the approved Baseline-1 tables.

### Balance and AI
Follow the GDD order:
1. Economy/combat model and spreadsheet or headless equivalent.
2. Self-play and thousands of deterministic matches.
3. Card and side win-rate reports.
4. Human closed test.
5. BAL proposal only when evidence shows a metric outside target.

AI is a player of the same legal command interface. It must not bypass visibility, resources, cooldowns, or other rules.

### Unity and device tests
- Edit-mode tests for pure logic/data integration.
- Play-mode tests for scene, camera, input, UI, and presentation.
- Build checks for iOS and Android according to the approved platform sequence.
- Performance profiling on a representative 4GB RAM phone against the GDD's 30 FPS target.
- Two independent devices/accounts for real-time network, reconnect, and match completion.

## 7. Delivery workstreams

| Workstream | Deliverable | Depends on |
|---|---|---|
| A. Simulation core | Deterministic state, tick loop, map, economy, combat | Approved GDD data |
| B. Content pipeline | Validated terrain/building/squad/card data | Simulation schemas |
| C. Headless tools + AI | Repeatable match runner, AI baseline, metrics | Simulation core |
| D. Unity vertical slice | 4 regions, 3 squads, 10 cards, AI match, temporary art | A + B |
| E. Match server | Authenticated commands, 10 Hz authority, snapshots, reconnect | A + protocol |
| F. Online integration | Matchmaking, room handoff, two-device tests | E + identity bridge |
| G. Production client | Full map, UI, effects, tutorial, audio, optimization | D + validated gameplay |
| H. Progression/release | Collections, missions, rewards, analytics, store, QA | Account services + stable match |

Workstreams A, B, and parts of C can proceed in parallel after schemas are agreed. Final art should wait for the vertical-slice fun gate specified in the GDD.

## 8. Acceptance gates

### Gate 0 — architecture approved
- Runtime boundaries and identity flow documented.
- Determinism representation and command protocol defined.
- Unity version, target platforms, and build agents confirmed.
- No production game code begins before this gate.

### Gate 1 — simulation proof
- Map and core economy/combat rules run headlessly.
- Determinism and core invariant tests pass.
- Metrics export reproducibly.

### Gate 2 — vertical slice
Match the GDD: 4 regions, 3 squads, 10 cards, one player against AI, no network. The slice must be fun with temporary visuals before final art.

### Gate 3 — full rules
16 regions, 60 cards, buildings, progression, AI, all Baseline-1 systems, and reproducible self-play reports.

### Gate 4 — online proof
Two independent clients complete a real-time match; server authority, reconnect, snapshots, command ordering, and results pass.

### Gate 5 — release candidate
GDD performance and balance targets, tutorial completion, mobile QA, progression/reward verification, crash/error monitoring, and store compliance pass.

## 9. Schedule baseline

The GDD's own roadmap totals 55 weeks of named phases (approximately 12.7 months) and states 14–18 months including risk margin. This remains the documented baseline estimate, not a measured forecast.

AI assistance can reduce drafting, code generation, test authoring, and documentation time. It cannot remove Unity import/build cycles, integration failures, device profiling, real network testing, original asset production, or human playtesting. A shorter forecast should be issued only after Gate 0 and the first working simulation slice provide actual throughput data.

## 10. Approval checklist

These are architecture approvals, not gameplay-rule changes:

1. Approve Unity 6 project isolated under `unity/X12O`.
2. Approve a pure C# simulation library shared by client and server.
3. Approve evaluating a dedicated .NET authoritative match host, with Nakama limited initially to matchmaking/presence if selected.
4. Approve Firebase Auth/Firestore/Cloud Functions for account and progression responsibilities.
5. Approve keeping the existing Flutter/NEXUS app untouched and archived in place during migration.

Until these are approved, this plan is a proposal only. No Unity project, server service, or production game code has been created by this document.
