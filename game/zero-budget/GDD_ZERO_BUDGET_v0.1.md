# X12O — Game Design Document v0.1 (Zero-Budget Edition)

- **Product:** X12O
- **Document status:** First redesign baseline; design proposal approved under the owner's full redesign authorization
- **Revision:** GDD-ZB-0.1
- **Date:** 2026-12-19
- **Repository:** `sbikazis/X12O`
- **Branch:** `zero-budget-redesign`
- **Budget constraint:** USD 0 cash expenditure before first revenue
- **Replaces as active design baseline:** Unity/Hybrid-3D/iOS-first assumptions in GDD v2.0 Baseline-1
- **Source lineage:** X12O v2.0 Baseline-1, reinterpreted for a browser-first zero-budget product
- **Related governance:** `game/zero-budget/REDESIGN_CHARTER.md`, `game/zero-budget/DECISION_LOG.md`

> This is a new design baseline, not a claim that any game code exists, that a build has passed, or that the proposed free tiers are unlimited. Numeric balance values are provisional until simulation and playtesting.

---

## 1. Product vision

X12O is a real-time competitive strategy game about building a compact empire, expanding across a contested battlefield, managing a constrained economy, commanding specialized squads, and using a small set of tactical abilities at decisive moments.

The core experience must feel strategic rather than click-intensive. Players win through map control, economic timing, positioning, composition, and tactical decisions—not through random card draws, paid advantages, or excessive actions per minute.

### 1.1 Product promise

**Build an empire. Control the routes. Outthink the rival.**

### 1.2 Design pillars

1. **Territory is the board:** geography determines expansion, income, movement, vision, and tactical opportunities.
2. **Readable real-time decisions:** the player can understand why an action succeeds, fails, or becomes available.
3. **Strategy over randomness:** no random hand draw; tactical options are selected or visible, with costs and cooldowns creating meaningful timing.
4. **Economy creates trade-offs:** growing the army competes with investing in production and infrastructure.
5. **Fair competition:** no purchase, ad, account level, or grind provides competitive power.
6. **Small scope, expandable rules:** a complete small game comes before a large content catalogue.
7. **Deterministic outcomes:** identical initial states and command sequences must reproduce identical simulation results.

## 2. Product format and audience

- **Primary release format:** browser game, responsive for desktop and mobile browsers.
- **Installability:** PWA capability where supported; installation is optional.
- **Primary control:** mouse/keyboard on desktop and touch on mobile.
- **Initial game mode:** single-player match against AI, playable without account or network after the game assets load.
- **Long-term competitive mode:** online 1v1, private room first, ranked matchmaking only after stability and player population justify it.
- **Native iOS/Android apps:** deferred. A mobile browser experience is part of the first product, not a temporary mockup.
- **Target session:** approximately 10–20 minutes for the MVP; the expanded game's match cap remains a design variable to be validated.

## 3. Core match loop

1. Read the map and identify safe production, expansion routes, and contested ground.
2. Allocate early resources between economy, structures, and squad production.
3. Claim neutral territory to extend income, vision, and access.
4. Scout the opponent and infer their strategy from visible territory and units.
5. Position squads to defend, threaten, escort, or contest regions.
6. Use tactical abilities at the right location and timing.
7. Capture or neutralize the opponent's critical territory/objective.
8. Win through the defined objective or through superior control at the match limit.

A strong match should contain an opening economy decision, a first expansion contest, at least one meaningful tactical engagement, and a decisive endgame. Avoid long periods where neither player has a useful decision.

## 4. Match structure

### 4.1 Players and sides

- The eventual competitive format is 1v1.
- Both sides begin from mirrored starting positions.
- The MVP uses one human player versus AI on the same rules.
- The AI has no hidden resource bonuses, extra vision, free actions, or access to information the human player does not possess.

### 4.2 Match phases

- **Opening:** protected setup and initial expansion. The player learns the map and invests in production.
- **Contest:** neutral and central territory becomes contested; armies meet and tactical abilities matter.
- **Pressure:** players choose between economy, reinforcement, defensive recovery, and a route toward the enemy objective.
- **Resolution:** the objective is captured/destroyed or the match ends by control score.

The old exact protection windows and card unlock timestamps are not carried over automatically. The new values will be selected after the MVP pacing simulation.

### 4.3 Match duration

The first playable slice targets 10–20 minutes, with a hard cap selected after simulation. The previous 30-minute cap is retained as a ceiling candidate for the expanded game, not a required MVP duration.

## 5. Battlefield and territory

### 5.1 MVP map

The MVP uses **four connected regions** arranged symmetrically:
- Home region A: starting core and initial production.
- Forward region A: first expansion and staging area.
- Forward region B: mirrored staging area for the opponent.
- Home region B: opponent core and initial production.

At least one neutral/contested route connects the two sides. The layout must support more than one viable attack route where practical; avoid a single unavoidable choke that decides every match.

### 5.2 Expanded map

The expanded design may grow toward the original 16-region structure and varied terrain. Each additional region must create a meaningful route, resource, vision, or tactical decision. Map size is not increased merely to make the game appear larger.

### 5.3 Region state

Each region has:
- Stable region ID and neighbor list.
- Owner: player A, player B, neutral, or contested.
- Terrain type.
- Resource/production tags.
- Occupying squads and structures.
- Visibility state per player.
- Capture progress and contest state.

### 5.4 Capture rules

- Neutral regions can be claimed by a valid friendly presence and a capture action/hold condition.
- Enemy-owned regions require the defender to be displaced or suppressed before capture can complete.
- A region with active forces from both sides is contested and does not change owner until the capture condition is satisfied.
- Capture progress, interruption, and reset rules must be deterministic and clearly visible.
- The MVP avoids hidden capture modifiers.

## 6. Victory and defeat

The core identity retains a meaningful empire objective rather than reducing the game to kill-count.

### 6.1 Primary objective

Each player has a **Core** in their home region. The Core represents the empire's command center and is the primary strategic objective.

### 6.2 MVP victory condition

The MVP uses a simplified, testable objective:
- Win by destroying or capturing the opponent's Core after meeting the map/assault conditions.
- If neither Core is defeated by the time limit, compare control score using owned regions and Core condition.
- A simultaneous decisive defeat is a draw.
- The exact Core health, capture duration, and score weights are balance parameters to be set in the simulation specification.

### 6.3 Comeback and recovery

A Core becoming vulnerable must not automatically end the match if a player still has a fair, understandable recovery path. Recovery must be achievable through territorial control and defensive play, not arbitrary invulnerability. The MVP should test one recovery mechanic only; avoid stacking multiple comeback bonuses before balance data exists.

## 7. Economy

### 7.1 MVP resources

The MVP starts with **two resources**:
1. **Provisions:** support squad recruitment/upkeep and selected tactical actions.
2. **Materials:** construct and upgrade production/defensive structures.

This replaces the five-resource economy for the first playable slice. Additional resources such as stone, metal, or Aether may return only if they produce distinct strategic choices that cannot be represented cleanly by the two-resource model.

### 7.2 Resource rules

- Resources are stored in a global player inventory for the MVP; no physical transport or convoy simulation.
- Production is generated by owned, functioning structures and any explicitly defined Core income.
- Resource caps prevent unlimited stockpiling.
- Every spend is validated and applied atomically by the simulation.
- A failed action spends nothing.
- A queued action does not reserve resources until it becomes eligible to begin, unless the final rules explicitly state otherwise.
- Production pauses when its structure is disabled, captured, or destroyed.
- Resource income and upkeep are visible in a concise per-minute summary.

### 7.3 Economic choices

The player should regularly choose between:
- More production now.
- More squads now.
- A defensive structure.
- Saving for a stronger squad or tactical ability.

No resource should exist solely as a second currency with no distinct use.

## 8. Structures

### 8.1 MVP structure set

The first slice contains three functional structures:
- **Provision Farm:** produces Provisions.
- **Workshop:** produces Materials and enables basic squad recruitment.
- **Outpost:** improves local vision and supports territorial defense/capture.

The Core is a special objective structure and is not counted among the three buildable types.

### 8.2 Building rules

- Structures can only be placed in owned regions with an available build slot.
- Build costs are paid only when construction starts successfully.
- Construction has a visible progress state.
- A disabled structure pauses its production/effect.
- A destroyed structure is removed and does not silently transfer queues to a new owner.
- Capturing a region transfers control of surviving structures according to a single consistent ownership rule; active construction orders are cancelled or resolved as specified in the simulation contract.
- The MVP uses one level per structure. Upgrade tiers are deferred until the base economy is proven.

## 9. Squads and combat

### 9.1 MVP squad roster

Three roles are sufficient to test a readable counter system:
- **Guard:** durable frontline defender; effective at holding ground.
- **Ranger:** ranged pressure and scouting; vulnerable when engaged up close.
- **Raider:** mobile flanker; effective against exposed ranged squads and structures, weaker in a sustained frontal fight.

The names are working labels and may be changed for the final world identity.

### 9.2 Squad rules

- A squad is one simulation entity; individual soldiers are visual decoration only.
- Each squad has health, role, owner, region/path position, movement state, target, attack cooldown, and status effects.
- Movement uses a graph of connected regions in the MVP; no free-roaming 3D navigation.
- Orders are explicit: move, attack, defend/hold, and retreat.
- The simulation determines legal range, path, attack timing, damage, and target selection.
- The client may predict visual movement but cannot decide authoritative combat results in online play.
- The MVP caps active squads per player to protect clarity and performance. The exact cap is a balance parameter.

### 9.3 Combat model

- Combat is automatic after valid squads enter range and acquire targets.
- Role counters are meaningful but not absolute: positioning, numbers, terrain, and support can overcome a modest role disadvantage.
- Damage is calculated from integer/fixed-point values.
- Armor, cover, and status effects use explicit, ordered modifiers.
- No random critical hits in the MVP.
- Target priority and tie-breaking are deterministic.
- A squad is defeated when health reaches zero; defeat events are recorded once.
- The MVP avoids complex morale, formation simulation, individual soldier physics, and detailed collision.

## 10. Tactical abilities (cards)

### 10.1 Design direction

Cards remain a defining part of X12O, but they are redesigned as **visible tactical abilities**, not a collectible barrier or random hand system.

- No random draw during a match.
- All available abilities are visible to the player.
- A match loadout is selected before the match, but the MVP may use a fixed curated loadout to reduce UI and balancing work.
- Each ability has a clear target, cost, cooldown, range/region requirement, and readable effect.
- The same ability design uses one shared cooldown; duplicate copies cannot bypass it.
- Competitive power is not sold.
- Abilities must not make routine actions such as moving a squad or starting a basic build depend on drawing a card.

### 10.2 MVP ability set

The MVP begins with four abilities:
1. **Rally:** short movement/attack tempo boost for selected friendly squads.
2. **Fortify:** temporary defensive protection for a friendly region or Core.
3. **Recon:** reveal enemy activity in a target region for a limited time.
4. **Disrupt:** temporarily reduce an enemy production structure's output; it must have counterplay and a clear warning.

Each ability is activated through a simple shared tactical energy/cooldown rule. Avoid implementing the old Will + rarity + resonance + duplicate ownership + Spoils stack in the first slice.

### 10.3 Expanded card catalogue

The original card catalogue is source material, not a mandatory MVP deliverable. Cards can return in families—summons, attack, defense, economy, command/intelligence, and structures—only after their unique gameplay role is demonstrated. Legendary entities, capture spoils, terrain resonance, and complex multi-condition activation are expansion candidates.

## 11. AI opponent

The AI is built on the same legal command interface as a human player.

### MVP AI capabilities
- Build a viable opening economy.
- Expand toward a neutral/contested region.
- Recruit and preserve a balanced squad mix.
- Defend its Core and important production.
- Recognize an exposed enemy route.
- Use tactical abilities when their conditions are satisfied.
- Retreat or regroup when a fight is clearly unfavorable.

### AI constraints
- No extra resources.
- No omniscient vision.
- No illegal commands.
- No hidden cooldown reductions.
- No special combat modifiers.

### AI architecture
A lightweight utility/priority system is preferred over a large neural model. It evaluates strategic needs (economy, defense, expansion, attack, recovery), selects a legal action, and emits a normal simulation command. This is deterministic when supplied with the same state and tie-break seed.

## 12. Progression and monetization

### 12.1 MVP progression

- No account-level power.
- No card rarity grind.
- No paid unlocks.
- Local settings and optional local progress may be saved in browser storage, with clear reset/export behavior.
- Online identity and cloud progression are deferred until a privacy-minimal design and compliant service path are justified.

### 12.2 Monetization principles

The first release should prove that players enjoy the game before monetization is added. The first revenue experiment may be optional support, pay-what-you-want distribution, or cosmetic supporter content through an eligible third-party creator platform.

- No pay-to-win.
- No paid tactical power.
- No loot boxes.
- No ads required to play or progress.
- No forced ads during matches.
- No payment integration in the MVP.
- Payment accounts and payouts must comply with provider age, country, identity, tax, and guardian requirements. No age restrictions are bypassed.

## 13. User interface and usability

### 13.1 Main match screen

- **Battlefield:** central region graph with ownership, structures, squads, paths, and capture progress.
- **Top bar:** match timer, both Core states, and current control score.
- **Resource bar:** Provisions, Materials, income, and upkeep.
- **Squad panel:** selected squad role, health, current order, and available commands.
- **Build panel:** available structures with cost and reason-disabled states.
- **Ability bar:** four visible tactical abilities with cooldown, cost, target, and disabled reason.
- **Event feed:** concise messages for capture, structure completion, squad defeat, and Core danger.

### 13.2 UX principles

- Never rely on color alone; combine color, icon, shape, and text.
- Every unavailable action explains why: insufficient resource, invalid region, cooldown, no build slot, out of range, or other explicit condition.
- Critical events are readable without sound.
- Avoid modal dialogs for routine actions.
- Provide undo/cancel only where the simulation can safely reverse an action; never imply that a committed combat outcome can be undone.
- Support keyboard and touch.
- Use scalable layout for small screens; no essential control may require hover.

## 14. Visual and audio direction

### 14.1 Visual style

Original 2D/2.5D tactical diorama:
- Strong terrain silhouettes and clear region boundaries.
- Illustrated structures with a consistent small set of reusable shapes.
- Squads represented by readable role silhouettes, banners, and compact animated markers.
- Restrained shadows, depth layers, and parallax for atmosphere.
- High contrast for ownership, selection, danger, and capture progress.
- Procedural/vector-first assets and original simple sprite animation.
- No copied characters, logos, maps, art, or distinctive trade dress from inspiration sources.

### 14.2 Performance policy

- Canvas 2D is the default renderer.
- No mandatory WebGL, 3D model loading, skeletal animation, or expensive post-processing.
- Render only what is visible and simplify distant/non-selected entities.
- The simulation tick is independent from the render frame rate.
- Performance budgets are measured on low-end devices before adding effects.

### 14.3 Audio

Audio is optional in the MVP. Use a small set of original or properly licensed cues only after the gameplay loop works. Every important event must remain understandable with audio muted. No paid sound libraries are required.

## 15. Technical design constraints

- TypeScript client and simulation.
- Pure simulation module with no browser APIs or rendering dependencies.
- Fixed-step updates; rendering interpolation is cosmetic.
- Integer/fixed-point authoritative quantities.
- Stable entity IDs and deterministic command ordering.
- Explicit state serialization and replay log.
- Unit tests for economy, capture, combat, victory, and edge cases.
- Browser UI communicates with simulation through typed commands/events.
- Static hosting for the offline MVP.
- Online server-authoritative rooms are a later phase and must be quota-tested on a free tier before public use.
- No paid backend or external account is required to play the first slice.

## 16. MVP content boundary

### Included
- One symmetric four-region map.
- One human player versus one AI.
- Two resources.
- Core objective and control-score resolution.
- Three squad roles.
- Three buildable structures plus Core.
- Four tactical abilities.
- Basic scouting/visibility.
- Complete match start, pause policy, win/loss/draw, restart, and result summary.
- Responsive browser UI.
- Deterministic simulation tests and AI-vs-AI test mode.

### Excluded from MVP
- Online multiplayer and matchmaking.
- Ranked ladder, seasons, clans, social systems.
- Native iOS/Android builds.
- 16-region full map.
- Five-resource economy.
- 60-card catalogue and permanent collection.
- Account progression and inventory.
- Paid store, ads, referral rewards, and payment processing.
- Full 3D, cinematic summons, advanced physics, voice chat, and large-scale analytics.

## 17. Testing and success criteria

A feature is not considered complete because it is documented or visually present. It must have a reproducible test.

### Simulation correctness
- Same seed/state/command sequence produces identical state hash.
- Illegal commands are rejected without partial resource spending.
- Capture ownership cannot be duplicated.
- A defeated squad cannot act again.
- Victory is emitted exactly once.
- Simultaneous decisive events resolve by documented deterministic ordering.

### Gameplay validation
- A new player can understand the core loop without external instructions.
- Both sides have viable opening strategies.
- There is more than one credible route to victory.
- No single squad or ability dominates all matchups.
- A match contains meaningful decisions and does not stall.

### Technical validation
- Static build runs without a paid service or account.
- Client remains usable on low-memory devices and common mobile browsers.
- CI type-check, lint, unit tests, and build succeed.
- No claim of online readiness until two separate clients pass reconnect, duplicate-command, and authoritative-state tests.

## 18. Balance governance

All numerical values are provisional until measured. Changes use a numbered decision/balance entry containing:
- Previous and new values.
- Evidence or test result.
- Intended gameplay effect.
- Regression tests required.
- Version in which the change becomes active.

Do not tune by intuition alone where simulation data can be collected. Avoid premature precision before the first playable slice.

## 19. Release roadmap

### Phase 0 — design and simulation contract
Deliver: complete MVP rules, command/event schemas, state model, content manifest, deterministic test plan.

### Phase 1 — headless simulation
Deliver: map, economy, capture, squad movement, combat, Core, victory, AI command loop, replay tests. No UI dependency.

### Phase 2 — browser playable slice
Deliver: responsive Canvas battlefield, selection, orders, build panel, ability bar, match result, local AI game.

### Phase 3 — closed playtest
Deliver: playtest notes, balance measurements, usability fixes, performance report, and updated GDD.

### Phase 4 — online proof
Deliver: private room-code 1v1 using server-authoritative rules only if free-tier quotas and reliability tests pass.

### Phase 5 — public web release and first revenue experiment
Deliver: public browser build, privacy-minimal telemetry if needed, optional compliant support route, and a transparent roadmap.

Native apps, large card collections, full terrain catalogue, and expanded content follow evidence and available revenue.

## 20. Open design parameters

The following are intentionally not frozen until the simulation contract and early tests:
- Exact resource starting amounts, production rates, upkeep, and caps.
- Exact region capture duration and interruption behavior.
- Core health, vulnerability, and recovery numbers.
- Squad health, damage, range, speed, and recruitment costs.
- Squad population cap.
- Structure costs, build times, and production rates.
- Tactical energy/cooldown numbers and ability durations.
- Exact match time limit and control-score weights.
- AI evaluation weights and difficulty parameters.
- Supported browser/device matrix and performance thresholds.
- Cloudflare free-tier suitability for online rooms at expected match traffic.

## 21. Glossary

- **Core:** the player's central objective structure.
- **Region:** a connected territory node on the battlefield.
- **Squad:** one authoritative simulation entity representing a group of soldiers.
- **Structure:** a persistent building that produces, defends, scouts, or enables actions.
- **Tactical ability:** a visible, limited-use action formerly represented by a card.
- **Simulation tick:** one fixed logical update step independent of rendering.
- **Command:** a player/AI request to change simulation state.
- **Event:** a fact emitted by the simulation after a state transition.
- **Replay:** an initial state plus ordered commands sufficient to reproduce a match.
