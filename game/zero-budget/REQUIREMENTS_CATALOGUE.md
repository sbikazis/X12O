# X12O — Zero-Budget Requirements Catalogue

- **Revision:** REQ-ZB-0.1
- **Source:** `GDD_ZERO_BUDGET_v0.1.md`
- **Branch:** `zero-budget-redesign`
- **Status:** Initial traceability baseline; requirements are design requirements, not implemented features.

Priority: **P0** required for MVP; **P1** important for MVP quality; **P2** deferred/expansion. Verification: **UT** unit test; **SIM** simulation test; **AI** AI batch test; **UI** browser/manual UI test; **CI** automated pipeline; **PLAY** human playtest; **OPS** operational verification.

## 1. Product and delivery

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| PROD-001 | P0 | The MVP shall run in a modern browser without a paid service or account. | A fresh browser session can load and play a complete local match after assets load. | UI, CI |
| PROD-002 | P0 | The MVP shall support one human player against one AI opponent. | Both sides use the same simulation rules and legal command interface. | SIM, AI |
| PROD-003 | P0 | The game shall support desktop mouse and mobile touch input. | All essential actions are reachable without hover and work at supported viewport sizes. | UI |
| PROD-004 | P0 | The first playable slice shall contain one symmetric four-region map. | Map topology, starting ownership, and routes are mirrored and validated. | UT, SIM |
| PROD-005 | P0 | The MVP shall provide a complete match lifecycle. | Start, play, win/loss/draw, result display, and restart work without refreshing the application. | UI, SIM |
| PROD-006 | P1 | The browser client should be installable as a PWA where supported. | Manifest and service worker are valid; unsupported browsers still play normally. | CI, UI |
| PROD-007 | P0 | No paid feature or account shall be required to play the MVP. | Build contains no mandatory payment, subscription, or login gate. | CI, UI |
| PROD-008 | P0 | Legacy NEXUS source and production data shall remain untouched by the redesign. | New files are isolated; no legacy source/data deletions or migrations occur. | Repository review |

## 2. Battlefield and territory

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| MAP-001 | P0 | Every region shall have a stable unique ID and deterministic neighbor list. | Duplicate IDs and invalid edges are rejected by content validation. | UT, CI |
| MAP-002 | P0 | MVP map shall define two mirrored home regions and two forward/contested regions. | Starting layout and connectivity pass symmetry checks. | UT |
| MAP-003 | P0 | Region ownership shall be one of player A, player B, neutral, or contested. | Invalid ownership values cannot enter simulation state. | UT |
| MAP-004 | P0 | Region capture shall require the documented friendly presence/hold condition. | Capture completes only when all conditions are met. | SIM |
| MAP-005 | P0 | Enemy presence shall interrupt or contest capture according to one deterministic rule. | Identical contest sequences produce identical progress and ownership. | SIM |
| MAP-006 | P0 | Region ownership changes shall emit exactly one capture event. | No duplicate event is emitted for one ownership transition. | UT |
| MAP-007 | P1 | The UI shall display ownership, capture progress, and contest state. | Players can identify region state without relying on color alone. | UI |
| MAP-008 | P1 | The map shall provide at least two viable strategic routes where topology allows. | Playtests show no single forced path dominates all matches. | PLAY, AI |

## 3. Economy and structures

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| ECO-001 | P0 | MVP economy shall contain Provisions and Materials only. | No third resource is required for any MVP action. | CI, SIM |
| ECO-002 | P0 | Resource inventories shall be non-negative and respect configured caps. | Any spend that would create a negative balance is rejected atomically. | UT |
| ECO-003 | P0 | Production shall be generated only by owned, functioning sources. | Disabled, destroyed, or enemy-owned sources do not produce for the player. | SIM |
| ECO-004 | P0 | Resource spending shall be atomic. | Failed actions spend nothing and do not partially mutate state. | UT |
| ECO-005 | P0 | MVP shall include Provision Farm, Workshop, and Outpost. | Each has a distinct validated function and build definition. | SIM |
| ECO-006 | P0 | Structures may be placed only in an owned region with a free build slot. | Invalid placements are rejected with a stable reason code. | UT |
| ECO-007 | P0 | Construction shall have an explicit progress state. | Completion occurs once at the configured simulation time. | SIM |
| ECO-008 | P0 | Disabled structures shall stop production/effects. | Production resumes only when the structure is re-enabled and owned. | SIM |
| ECO-009 | P1 | The UI shall show income, upkeep, current stock, costs, and disabled reasons. | Values match simulation state after every update. | UI |
| ECO-010 | P2 | Structure upgrade tiers are deferred from MVP. | No upgrade action is exposed in MVP content. | CI |

## 4. Squads, movement, and combat

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| UNIT-001 | P0 | MVP shall include Guard, Ranger, and Raider squad roles. | Each role has a distinct stat profile and intended counter relationship. | SIM, PLAY |
| UNIT-002 | P0 | A squad shall be one simulation entity; individual soldiers are visual-only. | No individual soldier affects authoritative health, targeting, or path rules. | Architecture review |
| UNIT-003 | P0 | Squads shall support move, attack, hold/defend, and retreat orders. | Each order validates target, ownership, and legal state. | UT, UI |
| UNIT-004 | P0 | Movement shall follow the region graph in MVP. | A squad cannot traverse a non-existent edge. | SIM |
| UNIT-005 | P0 | Combat shall resolve automatically when valid squads enter range. | Attack timing and target choice follow documented deterministic rules. | SIM |
| UNIT-006 | P0 | Combat math shall use integer or fixed-point authoritative values. | No floating-point drift affects authoritative health/damage. | UT, CI |
| UNIT-007 | P0 | Target priority and tie-breaks shall be deterministic. | Repeated identical combat states choose the same target. | UT |
| UNIT-008 | P0 | A defeated squad shall emit one defeat event and cannot act again. | Zero-health squads cannot issue movement/attack actions. | UT, SIM |
| UNIT-009 | P1 | Role counters shall be meaningful but not absolute. | Playtest and batch results show viable counterplay through positioning and numbers. | AI, PLAY |
| UNIT-010 | P1 | The MVP shall enforce a configured active-squad cap per player. | Attempts above cap are rejected with a clear reason. | UT, UI |

## 5. Core, victory, and match lifecycle

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| WIN-001 | P0 | Each player shall have one Core objective. | Core owner and state are represented in authoritative match state. | UT |
| WIN-002 | P0 | MVP shall support Core defeat as a decisive victory condition. | A valid Core defeat ends the match exactly once. | SIM |
| WIN-003 | P0 | Match timeout shall resolve using region control and Core condition. | Same final state always produces same result. | UT |
| WIN-004 | P0 | Simultaneous decisive defeat shall resolve as a draw. | Same-tick simultaneous defeat is consistently detected. | SIM |
| WIN-005 | P0 | Victory and defeat events shall be emitted exactly once. | No further gameplay commands mutate a completed match. | UT |
| WIN-006 | P1 | A limited comeback/recovery mechanic shall exist if tests show early Core pressure is unrecoverable. | Recovery is visible, bounded, and cannot create indefinite invulnerability. | SIM, PLAY |

## 6. Tactical abilities

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| ABIL-001 | P0 | MVP shall include Rally, Fortify, Recon, and Disrupt. | Each ability has a typed definition, target rule, cost, cooldown, and duration. | CI |
| ABIL-002 | P0 | Ability options shall be visible; no random hand draw shall be used. | Player can inspect all available MVP abilities throughout the match. | UI |
| ABIL-003 | P0 | Ability activation shall validate resources, cooldown, target, and ownership. | Invalid activation has no partial cost or state mutation. | UT |
| ABIL-004 | P0 | Basic movement and construction shall not require ability/card draws. | Player can issue routine commands without tactical ability availability. | UI, SIM |
| ABIL-005 | P1 | Every ability shall have readable counterplay and feedback. | Targeted player receives a fair, understandable signal where appropriate. | PLAY |
| ABIL-006 | P2 | Legacy rarity, resonance, duplicate upgrade, and Spoils mechanics are excluded from MVP. | No MVP logic depends on these systems. | Architecture review |

## 7. AI

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| AI-001 | P0 | AI shall use the same legal command interface as the human player. | AI commands pass the same validator; illegal commands are rejected. | UT, AI |
| AI-002 | P0 | AI shall receive no extra resources or hidden vision. | AI observation is restricted to the same visibility model. | SIM |
| AI-003 | P0 | AI shall perform economy, expansion, recruitment, defense, and attack decisions. | A full AI match reaches a valid terminal state. | AI |
| AI-004 | P1 | AI decisions shall be deterministic for a given state and tie-break seed. | Repeated AI-vs-AI runs reproduce the same command stream. | AI |
| AI-005 | P1 | AI difficulty shall adjust decision quality, not grant hidden bonuses. | Difficulty profiles use different evaluation/planning depth only. | AI, PLAY |

## 8. Determinism, architecture, and quality

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| TECH-001 | P0 | Simulation package shall not depend on DOM, Canvas, browser clocks, or rendering. | Package runs headlessly in CI. | CI |
| TECH-002 | P0 | Simulation shall advance using a fixed logical tick. | Rendering frame rate cannot change authoritative outcomes. | UT |
| TECH-003 | P0 | Commands shall have stable ordering and validation. | Same ordered command stream reproduces same state. | UT |
| TECH-004 | P0 | State shall be serializable and hashable deterministically. | Canonical serialization produces identical hashes for equivalent states. | UT |
| TECH-005 | P0 | Simulation shall emit typed events for state transitions. | Events are ordered, uniquely identified, and replayable. | UT |
| TECH-006 | P0 | Unit tests shall cover economy, capture, combat, Core, and victory. | CI fails on regression in required rules. | CI |
| TECH-007 | P1 | AI-vs-AI batch simulation shall produce machine-readable match summaries. | Batch output includes winner, duration, region control, and ability usage. | AI |
| TECH-008 | P1 | Browser rendering shall be decoupled from simulation tick. | UI interpolation does not mutate simulation state. | Architecture review |
| TECH-009 | P1 | The client shall explain why an action is unavailable. | Each rejection maps to a stable human-readable reason. | UI |
| TECH-010 | P1 | Build and test tooling shall run in free hosted CI without requiring local Unity/Xcode. | CI type-check, lint, tests, and build complete within available free quotas. | CI |

## 9. Privacy, monetization, and operations

| ID | Priority | Requirement | Acceptance criteria | Verification |
|---|---|---|---|---|
| SAFE-001 | P0 | MVP shall not require account creation or collect personal data to play. | No mandatory identity/profile data is requested. | UI, review |
| MON-001 | P0 | MVP shall not sell competitive power. | No paid unit, resource, ability, stat boost, or gameplay advantage exists. | Content review |
| MON-002 | P0 | MVP shall not include loot boxes or forced advertisements. | No random paid reward or ad gate is present. | Content review |
| MON-003 | P2 | Optional support/payment may be considered after public validation and adult-managed compliance. | No payment flow is enabled until eligibility, age, country, tax, and payout requirements are verified. | OPS |
| OPS-001 | P0 | Free-tier hosting shall not silently incur charges. | Billing is disabled or hard-limited; no paid fallback is enabled automatically. | OPS |
| OPS-002 | P1 | Online multiplayer shall not be declared ready before quota, reconnect, and authority tests pass. | Two independent clients pass documented soak and failure tests. | OPS, SIM |

## 10. Traceability rules

- Each implementation task must reference one or more requirement IDs.
- Each requirement must have at least one verification method.
- A requirement is **Implemented** only when code exists.
- A requirement is **Verified** only when its acceptance criteria pass.
- Scope changes require an update to this catalogue and the decision log.
- Deferred requirements remain visible and are not silently deleted.
