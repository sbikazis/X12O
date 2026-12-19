# X12O — MVP Scope and Acceptance Criteria

- **Document ID:** ZBR-A03
- **Revision:** 0.1
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Provisional baseline for detailed rules design
- **Parent:** `GDD_ZERO_BUDGET_v0.1.md`, `REQUIREMENTS_CATALOGUE.md`
- **Purpose:** Freeze the smallest complete, testable game slice before technical architecture and implementation.

## 1. MVP definition

The MVP is a complete, locally playable browser strategy match: one human player against one deterministic AI opponent on one symmetric four-region battlefield. It must demonstrate the full strategic loop—secure territory, gather and spend resources, construct useful buildings, command squads, fight over contested ground, and defeat the opposing Core.

The MVP is **not** the complete long-term X12O vision, an online service, or a production launch. Its purpose is to prove that the core match is understandable, strategically interesting, stable, and feasible to build and host at a $0 cash budget.

### 1.1 Fixed content boundary

| Element | MVP quantity / definition |
|---|---|
| Match format | 1 human vs 1 AI, offline/local |
| Battlefield | One fixed, symmetric map with 4 connected regions |
| Resources | 2: Provisions and Materials |
| Structures | 3 buildable types: Provision Farm, Workshop, Outpost |
| Objective | One Core per player |
| Squad roles | 3: Guard, Ranger, Raider |
| Tactical abilities | 4: Rally, Fortify, Recon, Disrupt |
| Match duration | Target 10–20 minutes; provisional hard cap 20 minutes |
| Simulation | Fixed-step deterministic simulation |
| Client | Responsive browser interface; desktop first, touch-capable layout |
| Rendering | Original lightweight 2D/2.5D Canvas presentation |
| Network | None; no remote multiplayer in MVP |

The quantities above are scope constraints, not final balance values. Exact health, damage, production, costs, cooldowns, capture rates, and AI weights are assigned in A04–A06 and remain provisional until simulation evidence supports them.

### 1.2 Battlefield structure

The four regions form one connected, symmetric lane/diamond-like battlefield:

1. **Home West:** one player's home region.
2. **Forward West:** contested region connected to both home regions through the central route.
3. **Forward East:** contested region connected to both home regions through the central route.
4. **Home East:** the opposing home region.

The map must provide at least two meaningful routes between home areas, avoid a single unavoidable choke point, and give both sides equivalent starting conditions. Exact coordinates, paths, and visual geometry belong to A07/A08 and implementation data; they must not change the four-region scope.

## 2. Included functionality — MUST HAVE

### 2.1 Match lifecycle
- Start a new match from a clear start screen.
- Initialize both sides with symmetric starting state and deterministic seed.
- Pause/resume local simulation without advancing game time while paused.
- Show a clear active-match state.
- Resolve victory, defeat, or timeout deterministically.
- Present a result screen and allow a fresh match.
- Prevent commands after the match has ended.

### 2.2 Regions and control
- Render all four regions and their connections.
- Each region has an owner/control state: neutral, player, or AI.
- Units can enter valid connected regions.
- Region capture follows explicit progress, contesting, interruption, and ownership rules defined in A04.
- Region ownership must visibly affect at least one strategic system (resource generation, access, or objective pressure).
- The UI communicates ownership and capture progress without requiring hidden information.

### 2.3 Economy
- Track Provisions and Materials independently for each side.
- Display current amount and resource changes.
- Define starting stock, production, storage limits if any, and costs in A04.
- Resource changes must be deterministic and cannot produce negative balances.
- Insufficient resources reject an action without partially applying it.
- Economy updates use simulation ticks, not frame rate.

### 2.4 Structures
- Support placement/building of Provision Farm, Workshop, and Outpost in legal regions.
- Validate region ownership, placement rules, resource costs, and any per-region restrictions.
- Show construction progress and completed/disabled/destroyed states as applicable.
- Structures must have distinct strategic purposes.
- Building must be interruptible or resolvable under combat/capture according to A04.
- The Core is an objective entity, not one of the three buildable structures.

### 2.5 Squads and orders
- Support Guard, Ranger, and Raider squad roles.
- Create squads through the defined production/recruitment loop.
- Select one or more friendly squads.
- Issue move orders only to legal reachable destinations.
- Show squad location, role, health/status, and current order.
- Orders have deterministic validation and execution.
- Invalid orders produce clear feedback and do not corrupt or partially mutate state.

### 2.6 Combat
- Resolve attacks between valid hostile targets using explicit range, target, timing, damage, and defeat rules from A04.
- Apply deterministic target selection and tie-breaking.
- Communicate attack, damage, defeat, and disengagement states through readable feedback.
- Prevent attacks on invalid, friendly, invulnerable, or otherwise ineligible targets.
- Combat cannot rely on random values unless they are generated from the match seed and specified deterministic stream.

### 2.7 Tactical abilities
All four abilities are available through visible UI controls:
- **Rally:** temporary improvement to friendly squad coordination/combat readiness.
- **Fortify:** temporary defensive benefit to a valid friendly target/region.
- **Recon:** temporary information/visibility benefit.
- **Disrupt:** temporary interference with a valid hostile target/system.

Each ability must have a defined target type, range/eligibility, cost, cooldown, duration, effect, cancellation behavior, and feedback in A05. Abilities must be usable through clear controls; no random card draw or hidden hand is part of the MVP.

### 2.8 Core and victory
- Each side has one Core with visible status/health.
- The opposing Core is the primary match objective.
- The rules define how a Core becomes attackable, how damage is applied, and how destruction is prevented or resolved.
- Core destruction ends the match immediately and awards the correct result.
- Timeout at the hard cap resolves through a deterministic, visible comparison rule defined in A04; no draw/undefined terminal state is permitted.
- Simultaneous terminal conditions use a documented deterministic tie-break rule.

### 2.9 AI opponent
- AI can start, develop, defend, expand, produce squads, issue orders, use abilities, and pursue the Core.
- AI actions must be legal under the same rules as human actions.
- AI has a finite decision cadence and cannot issue unlimited actions per tick.
- AI decisions and tie-breaks are deterministic for a given seed and state.
- AI difficulty in MVP is one baseline profile; multiple difficulty modes are excluded.
- AI must not read hidden future outcomes or bypass costs, cooldowns, movement, or visibility rules.

### 2.10 Interface and accessibility
- Start, in-match, pause, and result states are present.
- Resource, region, Core, squad, structure, ability, and match status are legible.
- Selection and command feedback are immediate and unambiguous.
- Essential controls have labels/icons plus accessible text alternatives where practical.
- Layout remains usable at a 1280×720 desktop viewport and a 390×844 mobile viewport; mobile is a responsive usability target, not a promise of identical desktop ergonomics.
- No essential information is conveyed by color alone.

## 3. Explicit exclusions — NOT IN MVP

The following are deliberately excluded to protect the zero-budget first playable milestone:

- Online multiplayer, matchmaking, lobbies, chat, friends, ranked seasons, spectators, and server-authoritative rooms.
- Accounts, cloud saves, cross-device progression, inventories, card collection, trading, and permanent unlock systems.
- Unity, native iOS/Android applications, 3D real-time rendering, advanced physics, and high-end visual effects.
- The old 16-region battlefield, five-resource economy, seven terrain types, 40-squad target, and large card catalogue from historical design versions.
- More than four regions, two resources, three buildable structures, three squad roles, or four abilities.
- Multiple maps, campaigns, story mode, tutorials with branching content, and multiple AI difficulty settings.
- Procedural map generation, user-generated content, modding, replay sharing, and cloud analytics.
- Ads, purchases, paid boosts, loot boxes, subscriptions, pay-to-win, and any monetization requirement for game progression.
- External paid APIs, paid hosting, paid assets, paid fonts, paid software, and services requiring a billing account.
- Guaranteed support for old local browsers or the user's 2011 Mac as a native development workstation. Development and CI must use free hosted tooling where possible.
- Full production polish, localization beyond the initial language, advanced accessibility certification, and release marketing.

An excluded feature cannot be added to MVP by implication. It requires a deliberate scope revision and updated acceptance criteria.

## 4. Acceptance criteria

A feature is accepted only when its observable behavior is implemented and verified by automated test, reproducible manual test, or both. A document describing a feature is not evidence that it works.

| ID | Area | Acceptance condition | Verification |
|---|---|---|---|
| MVP-001 | Start | A new match initializes exactly one human and one AI with symmetric valid starting state. | Automated initialization test |
| MVP-002 | Map | Exactly four connected regions are loaded; both sides have equivalent home access and legal routes. | Map graph test + visual review |
| MVP-003 | Capture | Capture, contest, interruption, and ownership transitions follow A04 without impossible or stuck states. | State-transition tests |
| MVP-004 | Economy | Both resources update only through defined events/ticks; balances never become negative. | Unit/property tests |
| MVP-005 | Build | All three structures can be constructed under legal conditions and rejected under illegal/underfunded conditions. | Command tests |
| MVP-006 | Squads | All three squad roles can be produced, selected, moved, and assigned valid orders. | Simulation tests |
| MVP-007 | Movement | Movement follows map connectivity and cannot cross disconnected/illegal routes. | Path and boundary tests |
| MVP-008 | Combat | Legal attacks resolve; invalid targets are rejected; combat ends consistently. | Combat scenario tests |
| MVP-009 | Abilities | All four abilities validate target, cost, cooldown, duration, and effect. | Ability scenario tests |
| MVP-010 | Core | Core damage/destruction and match termination follow one authoritative rule path. | Victory-condition tests |
| MVP-011 | Timeout | Every timeout state resolves to a winner or explicitly defined tie; no match remains active past cap. | Boundary and batch tests |
| MVP-012 | AI | AI completes a match-capable loop without illegal actions or bypassing shared rules. | AI-vs-AI and human-vs-AI tests |
| MVP-013 | Determinism | Same seed and same ordered command stream produce identical state hashes at every checkpoint. | Replay/hash regression |
| MVP-014 | Pause | Pausing freezes simulation time; resuming continues from the same state. | Lifecycle test |
| MVP-015 | UI feedback | Every rejected command explains the reason; every accepted command produces visible state/feedback. | Manual UX checklist |
| MVP-016 | Responsive UI | Core gameplay controls and status remain usable at the two target viewport sizes. | Browser viewport review |
| MVP-017 | Performance | On a representative modern desktop browser, simulation sustains the chosen target tick rate with no persistent backlog during a 20-minute match. | Profiling; target tick rate fixed in B05 |
| MVP-018 | Stability | No uncaught runtime error, invalid state, or softlock across the release-gate match batch. | Automated batch + browser smoke test |
| MVP-019 | Build | Clean hosted CI install/build/test succeeds using locked dependencies and no paid service. | CI run |
| MVP-020 | Fresh start | A completed match can be followed by a new match without stale entities, timers, or results leaking. | Lifecycle regression |
| MVP-021 | No network dependency | A started match remains playable with network access disabled after the application assets are loaded. | Offline browser test |
| MVP-022 | Scope | No excluded MVP feature is required to complete the core match loop. | Scope audit |

## 5. MVP exit gates

The MVP is ready for structured human playtesting only after all gates below pass:

### Gate A — Rule and simulation correctness
- All acceptance criteria MVP-001 through MVP-014 pass.
- Automated tests cover normal, boundary, invalid-command, and simultaneous-event cases.
- No unresolved critical/high-severity state corruption or match-stalling defect remains.
- Deterministic replay reproduces identical state hashes for the same seed and command stream.

### Gate B — AI batch stability
- Run at least **30 AI-vs-AI matches** across a documented set of seeds.
- Run at least **10 human-command-script vs AI matches** (scripts exercise legal and intentionally invalid commands).
- All 40 matches reach a valid terminal outcome within the 20-minute simulated cap.
- Zero softlocks, negative resource balances, illegal ownership states, or unbounded action queues.
- Record match duration, winner, timeout frequency, invalid AI action count, and terminal reason. This gate validates stability, not balance.

### Gate C — Human playability
- At least **5 external playtesters** complete a match without developer intervention.
- At least 4 of 5 can explain the primary objective and how to issue a squad movement order after a short unassisted first session.
- At least 4 of 5 can identify why a build or ability action is unavailable from the UI feedback.
- Collect qualitative feedback on clarity, pacing, strategic choices, and frustration; document issues before changing balance.

### Gate D — $0 delivery
- Application can be built and previewed using free tools/services only.
- No paid API, paid asset, billing activation, or required subscription is present.
- A static-hosting deployment path is documented with quota/terms caveats.
- No payment, ad, or monetization flow is needed to play or finish a match.

### Gate E — Release hygiene
- MVP-015 through MVP-022 pass.
- No known blocker prevents a new player from starting, playing, finishing, and restarting a match.
- Known limitations and browser support assumptions are documented.
- The product is labeled **playtest build**, not production-ready or commercially validated.

## 6. Balance and numeric tuning policy

A03 fixes the content boundary and observable completion requirements; it does not invent final balance numbers. A04–A06 must provide a complete initial numeric ruleset, including:
- Starting resource quantities and income rates.
- Structure and squad costs, build/recruit times, health, and effects.
- Movement speeds, attack ranges, damage, attack cadence, and target priorities.
- Capture rates, contest behavior, and region effects.
- Ability costs, cooldowns, durations, and effect magnitudes.
- Core health, protection/attack eligibility, and timeout comparison.
- AI decision cadence and deterministic tie-breaks.

Every numeric value must have a rationale or testable role, be centralized as data, and be adjustable without rewriting simulation logic. Balance is provisional until playtest evidence exists. Do not tune by changing values ad hoc without recording the test seed/scenario and observed effect.

## 7. Definition of a complete vertical slice vs production release

**Complete MVP vertical slice:** a single-player browser build that contains the entire match loop, all scoped content, functional AI, deterministic simulation, clear UI feedback, restart, and the exit gates above. It is suitable for controlled playtesting.

**Production release:** a separate later milestone requiring broader device/browser coverage, security and privacy review, operational monitoring, accessibility and localization work, support process, legal review, and a validated distribution/monetization plan. Passing this MVP document does not imply production readiness, commercial success, or online multiplayer readiness.

## 8. Risks and controls

| Risk | Control |
|---|---|
| Scope creep recreates the old large game | Enforce the exact content counts in §1.1 and exclusions in §3. |
| Old Mac limits local tooling | Use browser-first workflow and free hosted CI; do not make local native builds a gate. |
| AI masks weak game design | Include human playtests; AI batch success alone is insufficient. |
| Determinism breaks across runtimes | Use integer/fixed-point simulation values, stable ordering, and checkpoint hashes; details in B03–B06. |
| Free-tier limits change | Keep deployment static and portable; document current quotas before choosing a provider. |
| Monetization distracts from validation | No monetization in MVP; first validate repeatable fun and retention qualitatively. |
| Numeric rules are premature | Keep them provisional until A04–A06 and test-driven tuning. |

## 9. Traceability and next step

- GDD source: `GDD_ZERO_BUDGET_v0.1.md`.
- Requirement source: `REQUIREMENTS_CATALOGUE.md`.
- This document defines the MVP boundary and exit gates; it does not replace detailed rules.
- **Next:** A04 — Game Rules Specification, covering region graph/capture, economy, construction, squad production and orders, movement, combat, Core, timeout, and simultaneous-event resolution.

## 10. Change control

Changes to the four-region map, content quantities, match format, offline-first boundary, or exclusions are major scope changes. Record them in `DECISION_LOG.md`, update this document and the requirements catalogue, and explain the effect on budget, schedule, testability, and the first playable milestone. Routine balance tuning within the defined content boundary is not a scope change.
