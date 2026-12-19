# X12O — Component Boundaries
## STEP 03 · GDD v2.0 · Baseline-1

**Status:** Proposed contracts. Boundaries prevent duplicated rules, circular dependencies and legacy contamination.

## 1. Dependency direction

~~~mermaid
flowchart LR
  CONTENT["Content Catalog"] --> SIM["Simulation Core"]
  AI["AI Policy"] --> API["Command API"]
  SIM --> PROJ["Read-only Projections / Events"]
  UNITY["Unity Presentation"] --> ADAPTER["Client Adapter"]
  ADAPTER --> API
  API --> SIM
  SERVER["Authoritative Match Host"] --> SIM
  SERVER --> AUTH["Identity Port"]
  SERVER --> STORE["Snapshot / Journal Port"]
  PLATFORM["Platform Adapters"] --> AUTH
  PLATFORM --> STORE
~~~

The simulation core knows no Unity, transport, database or identity vendor. Unity uses the simulation API for offline training; online outcomes come from the server. The server embeds the same simulation assembly and owns the only authoritative online instance. Content is immutable during a match.

## 2. Ownership matrix

| Component | Owns | May depend on | Must not own |
|---|---|---|---|
| Simulation Core | Match state, tick, rules, legality, outcomes | Content, deterministic utilities | Rendering, sockets, vendor SDKs |
| Map / World | Region graph, terrain, slots, corridors, visibility and ownership state | Simulation contracts | Mesh collider topology, camera |
| Economy / Buildings | Inventories, production, upkeep, building jobs and queues | Map modifiers | UI affordability guesses, persistence |
| Squads / Combat | Squad lifecycle, movement, targeting, damage, cohesion, attribution | Map, terrain, effects | Animation state, network authority |
| Card Engine | Eligibility, Will, cooldown, resonance, reservations, effect dispatch | Economy, map, squads, buildings, empire | Executable scripts in data |
| Empire / Victory | Tier, core, occupation, victory/draw/points | Region ownership, clock | Account XP/rank persistence |
| AI Policy | Observation analysis and command selection | Legal observation/command API | Hidden information, validation bypass |
| Content Pipeline | Schemas, IDs, versions, hashes, localization refs | Build/CI validation | Runtime authority |
| Match Host | Authentication boundary, sequencing, tick loop, match lifecycle | Simulation, storage, telemetry | Client-trusted state |
| Transport | Message delivery and reconnect channel | Match gateway | Gameplay calculations |
| Matchmaking | Queue, ranked/private eligibility, host assignment | Identity/rating service | Damage and match rules |
| Account/Progression | Profile, XP, inventory, deck presets, rank, missions, cosmetics | Auth, result verifier | Live match state |
| Unity Presentation | Scene, camera, input, UI, animation, VFX, audio, interpolation | Adapter and projections | Authoritative game rules |
| Telemetry | Privacy-filtered diagnostics and metrics | Client/server adapters | Tokens, passwords, unnecessary personal data |

## 3. Subsystem contracts

### Map ↔ Economy
Map exposes stable region IDs, ownership, terrain ID, slots, resource nodes and active modifiers. Economy reads them and returns production/upkeep effects. Economy never inspects Unity transforms or scene adjacency.

### Map ↔ Squads
Map exposes graph paths, corridor lengths, terrain and visibility queries. Squad movement uses simulation units. Authored visual splines may position visuals but cannot change path legality.

### Economy ↔ Buildings
Buildings own level, health, active/disabled/destroyed/occupied state and jobs. Economy applies production only to eligible buildings and enforces global caps/storage. Reservation is atomic: fully reserved or not started.

### Squads ↔ Combat
Squad state exposes combat stats and target handles. Combat resolves deterministic target selection, modifiers, damage, cohesion and attribution. Death/capture events emit once; VFX subscribe to events.

### Card Engine ↔ gameplay systems
Card Engine owns card-specific validation and dispatch. Effects call narrow commands on Map, Economy, Buildings, Squads or Empire; they do not mutate internal collections directly. Typed handlers centralize stacking and damage caps.

### Empire ↔ Map/Core
Map ownership changes are ordered events. Empire consumes them to evaluate occupation, core vulnerability/recovery and match outcome. Core state is authoritative simulation data.

## 4. Data ownership and trust

| Data | Source of truth | Client representation |
|---|---|---|
| Match clock, tick, result | Match host | Display-only projection |
| Resources, Will, cooldowns | Authoritative simulation | Read-only values |
| Region/building/squad ownership | Authoritative simulation | Rendered projection |
| Command acceptance/rejection | Match host | UI feedback |
| Account identity | Identity provider, verified server-side | Session token |
| Owned cards and saved decks | Progression store | Cached read-only view |
| Match-start loadout | Server-verified snapshot | Display |
| XP, rank and rewards | Result verifier + progression service | Confirmed update |
| Camera, selection, audio, preferences | Unity client | Local state |
| AI plan | AI policy | Not authoritative state |

## 5. Command and event contracts
Commands are requests, never facts. Examples: MoveSquad, ConstructBuilding, UpgradeBuilding, RecruitSquad, PlayCard, CancelJob. Every command is authenticated, sequenced, validated and assigned to a server tick.

Events are immutable facts with match ID, monotonically increasing server sequence, simulation tick, event type, schema version and typed payload. Examples: CommandRejected, ResourcesReserved, JobQueued, BuildingCompleted, DamageApplied, RegionCaptured, CardActivated, CoreCollapsed, MatchEnded.

Required invariants:
- No double spend; reservations are all-or-nothing.
- Single-slot facility requests queue FIFO; queued requests reserve nothing until rechecked.
- Server event order resolves same-time conflicts.
- Explicit status/reason codes support waiting, running, paused, completed and cancelled UI states.
- Retries are idempotent; duplicate client sequences cannot apply twice.

## 6. Unity boundary
Unity may interpolate confirmed projections, predict camera/selection feedback, show tentative command markers, and run local simulation for offline training/slice. It may not finalize online damage, cost, eligibility, ownership, capture, Spoils, ranking or rewards; use frame timing for gameplay; derive adjacency from colliders; expose hidden opponent state; or modify match content after start.

## 7. Versioning
Every protocol, event, snapshot and content catalog has a schema version. Handshake includes protocol version, simulation build ID, Baseline ID and content hash. Incompatible clients are rejected or updated; they never silently reinterpret cards. Snapshot restore requires compatible simulation or documented migration. Breaking changes require ADR and compatibility tests.

## 8. Legacy isolation
Do not import NEXUS domain classes, board models, AP/Energy/turn state, replay schemas or Worker game-rule modules. Existing Flutter, Worker, D1 and Durable Object namespaces remain isolated. Reuse only generic engineering patterns after review.
