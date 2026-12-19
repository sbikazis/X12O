# X12O — Game Rules Specification (MVP)

- **Document ID:** ZBR-A04
- **Revision:** 0.1
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Provisional first playable ruleset; ready for simulation modeling, not yet playtested
- **Parent documents:** `GDD_ZERO_BUDGET_v0.1.md`, `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md`
- **Scope:** Offline 1 human vs 1 AI, one symmetric four-region map

> All numbers in this document are initial balance hypotheses. They are chosen to form a complete internally consistent ruleset for implementation and automated simulation. They are not claimed to be balanced or playtested. Keep them in centralized data so they can be tuned without changing simulation logic.

## 1. Rule authority and terminology

1. The simulation state is authoritative. UI animation, visual positions, and client-side prediction never decide ownership, costs, damage, or victory.
2. All state-changing actions enter through validated commands.
3. A rejected command changes no gameplay state and spends no resources.
4. A successful cost-bearing command deducts its full cost atomically when it starts.
5. Simulation quantities are integers or fixed-point integers. No floating-point values are used for authoritative combat, economy, capture, or score.
6. A **region owner** is exactly one of `NEUTRAL`, `PLAYER`, or `AI`. A region may separately be flagged **contested**; contested is not a fourth owner.
7. **Squad** means one abstract combat unit. Individual soldiers are visual decoration only.
8. **Core** means the non-buildable home objective belonging to one side.
9. Rules are evaluated in a fixed tick/phase order. Simultaneous outcomes are resolved by the ordering rules in §12.

## 2. Map graph and initial state

### 2.1 Four-region graph

The map contains exactly four regions:

| ID | Display name | Initial owner | Purpose |
|---|---|---|---|
| R0 | Player Home | PLAYER | Player Core and starting economy |
| R1 | West March | NEUTRAL | Contested expansion route |
| R2 | East March | NEUTRAL | Mirrored expansion route |
| R3 | Rival Home | AI | AI Core and starting economy |

Undirected connections:

- R0 ↔ R1
- R0 ↔ R2
- R1 ↔ R2
- R1 ↔ R3
- R2 ↔ R3

There are no other connections. Both players have two routes toward the rival home, and the two forward regions connect to each other. This graph is mirrored by swapping R0 with R3 and R1 with R2.

### 2.2 Region data

Each region stores:
- Stable ID and sorted neighbor IDs.
- Owner.
- Contest flag derived from hostile ground forces being present together.
- Capture progress per potential capturing side.
- Up to two build slots.
- Structures and squads currently located there.
- Visibility state maintained separately for each player.

The MVP has no terrain modifiers. Regions are strategically differentiated by position, ownership, production buildings, and vision—not hidden terrain bonuses.

### 2.3 Starting state

Each side starts with:
- One Core in its home region: 500 Core HP.
- 100 Provisions and 80 Materials.
- One Guard squad and one Ranger squad in its home region.
- One Provision Farm and one Workshop in its home region, both completed.
- No Outpost.
- No active tactical ability cooldowns.
- No squad production queue.

The two sides receive identical starting state after the map mirror transformation. Starting structures occupy the two home-region build slots; a third building cannot be placed there unless a slot becomes free under a future scope revision. Forward regions have two free build slots each.

### 2.4 Build slots and legal placement

- Each region has two build slots.
- A structure can be placed only in a region currently owned by the issuing side.
- A region with hostile ground squads present cannot accept a new construction order.
- A structure occupies one slot while under construction and after completion.
- A structure destroyed or removed releases its slot.
- No structure stacking is permitted in one slot.
- Core does not consume a build slot.

## 3. Region control and capture

### 3.1 Ground presence

Only living Guard, Ranger, and Raider squads count as ground presence. Structures and the Core do not capture regions and do not contest capture by themselves.

### 3.2 Capture eligibility

A side can capture a region when:
- At least one of its living squads is present.
- No living enemy squad is present in that region.
- The region is not already owned by that side.

A squad entering a neutral or enemy region begins capture automatically. The player does not need a separate capture command.

### 3.3 Capture rate and duration

- Base capture duration: **20 seconds** of uninterrupted eligible presence.
- Each additional friendly squad beyond the first adds **+25% capture speed**, up to a maximum of +100%.
- Therefore 1, 2, 3, or 5+ squads capture in 20, 16, 13.34, and 10 seconds respectively (integer tick rounding applies).
- Squad role does not alter capture speed. A functioning friendly Outpost in the region applies an additional +25% capture speed after the squad-count bonus. Multiple Outposts do not stack; the region cap is one Outpost effect.
- Capture progress is stored as integer progress from 0 to 10,000 basis points.
- Capture advances once per simulation second using an integer accumulator.

### 3.4 Contest and interruption

- If at least one living squad from each side is present, the region becomes contested.
- While contested, capture progress is frozen for both sides.
- If one side has no living squads remaining, the other side resumes from the previously stored progress.
- If all squads leave before capture completes, progress decays toward zero at **half the normal single-squad capture rate**.
- If a region changes owner, all capture progress for both sides resets to zero.
- A region cannot change owner in the same tick that its final defending squad is defeated; capture starts on the next capture phase.

### 3.5 Ownership effects

- Owning a region grants build permission in its free slots.
- Each owned forward region contributes **+5 Control Score at timeout**.
- Home regions grant no control score.
- Provision Farms and Workshops produce only for their current region owner.
- Capturing a region transfers surviving structures to the new owner immediately; their production resumes for the new owner on the next economy phase.
- Existing construction in a region changes owner with the region. Its progress is preserved, but the new owner must pay no additional cost. This prevents capture from duplicating or refunding the already-paid cost.
- Squad ownership never changes when a region is captured; squads remain owned by their original side.

## 4. Economy

### 4.1 Resources and starting amounts

| Resource | Starting amount | Primary uses |
|---|---:|---|
| Provisions (P) | 100 | Squad recruitment and tactical abilities |
| Materials (M) | 80 | Structures and tactical abilities |

Resource values are whole units. The initial storage cap is **500 P** and **400 M** per side. Overflow production is discarded; no resource can exceed its cap or fall below zero.

### 4.2 Core income

Each living Core generates:
- **10 P per 10 seconds**.
- **5 M per 10 seconds**.

Core income stops only if that Core is destroyed. It is not affected by region capture or structure disruption.

### 4.3 Structure production

| Structure | Cost | Build time | Production/effect |
|---|---:|---:|---|
| Provision Farm | 60 M | 20 sec | +20 P per 10 sec |
| Workshop | 70 M | 25 sec | +10 M per 10 sec |
| Outpost | 45 M | 15 sec | +1 local vision level; +25% friendly capture speed in its region |

- A structure starts producing/effecting only after construction completes.
- Farm and Workshop production is applied every 10 seconds.
- Outpost has no resource output.
- A disabled, disrupted, or enemy-owned structure produces no benefit for its previous owner.
- The MVP has no upgrades and no upkeep cost for structures.
- Each side can have at most **4 owned structures** in addition to its Core. This cap includes structures under construction.

### 4.4 Atomic spending and affordability

- Structure cost is deducted when construction begins.
- Squad cost is deducted when recruitment begins.
- Ability cost is deducted when the ability successfully activates.
- If the side cannot afford the full cost, the command is rejected and nothing is deducted.
- Resource income and costs are processed in deterministic phase order; income in a tick is not available to a command accepted earlier in that same tick.

### 4.5 Income summary

The UI shows current P/M balances and a rolling per-minute estimate from the Core and functioning owned production structures. The estimate excludes one-time spending and clearly indicates if a structure is disabled.

## 5. Construction and production

### 5.1 Construction lifecycle

A construction order moves through:
`REQUESTED → VALIDATED → BUILDING → COMPLETED`
or is rejected before cost deduction.

- Only one construction order may be active per region at a time.
- A region's build slot is reserved when the order begins.
- Construction progresses in simulation time.
- Construction pauses while hostile squads occupy the region or the region is contested.
- If the region changes owner during construction, the order and slot transfer with it and progress is preserved.
- If the structure is destroyed before completion, the order is cancelled and the slot is released. No refund is issued.
- The MVP has no manual cancel/refund action.

### 5.2 Recruitment location and queue

- Recruitment is available only in a region with a functioning Workshop owned by the recruiting side.
- Each Workshop has one recruitment queue.
- Each queue holds at most **2 pending squads**, including the squad currently being produced.
- A squad appears in the Workshop's region when production completes.
- If the region is contested at completion, the squad still spawns but is marked unable to move or attack until the spawn region is no longer contested; it can still be targeted.
- If the Workshop changes owner or is destroyed, its active recruitment order is cancelled. The already-paid cost is not refunded.
- If the owner loses the region while the Workshop survives, the queue is cancelled immediately.

### 5.3 Squad recruitment values

| Squad | Cost (P/M) | Recruit time | HP | Movement | Attack range | Damage | Attack interval |
|---|---:|---:|---:|---:|---:|---:|---:|
| Guard | 50 / 15 | 15 sec | 180 | 1 region / 8 sec | Same region | 24 | 2 sec |
| Ranger | 45 / 25 | 18 sec | 100 | 1 region / 10 sec | Same or adjacent region | 18 | 3 sec |
| Raider | 55 / 20 | 16 sec | 125 | 1 region / 6 sec | Same region | 20 | 2 sec |

- Maximum active squads per side: **8**, counting squads in production queues only after they spawn.
- A recruitment order is rejected if completing it would exceed the active squad cap based on current squads plus queued squads.
- Squad health is restored only by a future explicitly specified effect; there is no passive regeneration in A04.
- No squad upkeep is charged in the MVP.

## 6. Squad movement and orders

### 6.1 Movement model

Movement is graph-based, not free-roaming. A move order names a destination region. The simulation calculates the shortest legal path through the map graph.

- One region edge is traversed per movement duration from the squad table.
- If multiple shortest paths exist, choose the lexicographically smallest sequence of region IDs.
- Movement begins in the next movement phase after command acceptance.
- A squad cannot move into a region that is not directly connected to its current region along its selected path.
- A new move order replaces the current move order after validation.
- A squad that reaches its destination becomes idle unless it has an attack/hold order.

### 6.2 Orders

MVP orders:
- **Move:** travel to a selected reachable region.
- **Attack:** pursue a selected visible hostile squad or hostile structure/Core if eligible.
- **Hold/Defend:** remain in the current region and automatically engage valid enemies entering its combat range.
- **Retreat:** move to the nearest owned region; ties use the path ordering rule.

Order validation:
- Only living friendly squads can receive orders.
- A target must exist, be hostile, and be visible/known where the order requires visibility.
- A squad cannot receive a command while in a terminal defeated state.
- Rejected orders preserve the previous valid order.
- Commands affecting multiple squads validate each squad independently; valid squads receive the order and invalid squads remain unchanged. The UI reports the per-squad result.

### 6.3 Engagement and movement interruption

- A squad with an Attack order pursues its target using the shortest legal path.
- A squad without an Attack order does not automatically leave its region to chase an enemy.
- When a squad is attacked, it may continue its current movement unless its order is Hold/Defend; no automatic path reversal occurs.
- A squad entering a region with hostile squads stops at the region boundary and participates in combat there.
- A squad cannot pass through an enemy-occupied region without resolving combat in that region.
- If the target is destroyed or becomes invalid, the Attack order ends and the squad becomes idle.

## 7. Combat

### 7.1 Combat eligibility and range

- Guard and Raider can attack hostile squads in the same region.
- Ranger can attack hostile squads in the same region or an adjacent region.
- A Ranger attacking an adjacent region must have line-of-sight according to visibility rules; in the MVP, all directly connected regions have baseline line-of-sight unless Recon/Disrupt or a future rule modifies it.
- A squad can attack only one target at a time.
- Combat is automatic when a valid target is in range and the squad has an eligible order/defensive engagement state.

### 7.2 Target selection

Target priority is:
1. Hostile squad currently attacking this squad.
2. Hostile squad with the lowest current HP.
3. Hostile squad with the shortest distance in graph edges.
4. Lowest stable entity ID.

A squad with an explicit Attack target prioritizes that target while it remains valid and in pursuit range. A Core/structure attack order is honored only if the objective eligibility rules in §8 are met.

### 7.3 Damage and role interactions

Base damage and interval are defined in §5.3. Role matchup multipliers:

| Attacker → target | Damage multiplier |
|---|---:|
| Guard → Guard | 100% |
| Guard → Ranger | 125% |
| Guard → Raider | 90% |
| Ranger → Guard | 90% |
| Ranger → Ranger | 100% |
| Ranger → Raider | 125% |
| Raider → Guard | 110% |
| Raider → Ranger | 125% |
| Raider → Raider | 100% |

Damage is calculated as integer:
`max(1, floor(baseDamage × multiplier / 100))`.

No critical hits, misses, armor rolls, morale, or random damage exist in MVP.

### 7.4 Attack cadence and simultaneous damage

- Attack interval is measured in simulation ticks.
- A newly acquired target does not receive an immediate free attack; the attack cooldown starts at the squad's defined interval.
- If multiple attacks become due in the same combat phase, all eligible attacks are collected from the phase-start snapshot and then applied together.
- A squad reduced to zero HP during a simultaneous volley still completes attacks already collected for that same phase.
- Defeat is recorded once, after all damage in that combat phase is applied.
- Defeated squads are removed from presence/capture calculations starting in the next tick's capture phase.

### 7.5 Structure damage

- Guard and Raider can damage hostile structures only when located in the same region and holding an explicit Attack order against the structure.
- Ranger cannot attack structures in MVP.
- Structure HP: Farm 120, Workshop 150, Outpost 180.
- Squad damage against structures is **50%** of its normal base damage, rounded down with a minimum of 1.
- Structures do not attack squads.
- A destroyed structure is removed, its build slot released, and its production/vision/capture effects end immediately after the combat phase.

## 8. Core objective and vulnerability

### 8.1 Core protection

- A Core begins at **500 HP**.
- A Core is protected while its home region is owned by its original owner.
- To expose the Core, the attacker must capture the defender's home region and maintain at least one living attacker squad in that region.
- When those conditions are met, the Core becomes vulnerable.
- If the defender regains home-region ownership, or all attacking squads leave/die, Core protection returns at the next objective phase.
- Core protection is derived from current region ownership and attacker presence; it is not a separate destructible shield entity.

### 8.2 Core attacks

- Guard and Raider can attack a vulnerable Core from its home region.
- Ranger can attack a vulnerable Core from the same or an adjacent region.
- Core damage is **50%** of normal squad base damage, rounded down with a minimum of 1.
- Core has no passive regeneration in MVP.
- Core cannot be captured as an inventory item or transferred to the attacker.
- Core destruction immediately ends the match.

### 8.3 Recovery

A player can recover by removing all hostile squads from its home region and retaking ownership of that region. This restores Core protection at the next objective phase. No automatic Core HP restoration occurs; this keeps recovery strategic but prevents free health loops.

## 9. Tactical ability interaction boundary

A04 defines how abilities interact with the core rules; full targeting, costs, durations, counterplay, and UI behavior are finalized in A05.

- **Rally:** may modify friendly squad movement/attack cadence temporarily; it cannot bypass movement graph, squad cap, or command validation.
- **Fortify:** may reduce incoming damage to a valid friendly squad/structure/Core for a limited time; it cannot make an exposed Core permanently invulnerable.
- **Recon:** may reveal hostile squads/structures in one target region temporarily; it does not reveal future AI commands.
- **Disrupt:** may temporarily suppress one hostile Farm or Workshop; it cannot delete resources already earned or retroactively cancel a completed action.
- Ability effects are applied in the status-effect phase before movement/combat resolution as specified in A05.
- If an ability target becomes invalid before activation, the command is rejected and no cost/cooldown is consumed.
- If a target becomes invalid after activation, the effect ends without refund.

## 10. Control score and timeout

### 10.1 Control score

Control Score is a snapshot value calculated at timeout, not a continuously accumulated currency:
- +5 points per owned forward region (R1 and R2).
- +1 point per 100 Core HP remaining, rounded down.
- +1 point per functioning owned structure, excluding the Core.

Formula: `5 × ownedForwardRegions + floor(remainingCoreHP / 100) + functioningOwnedStructures`. The UI may show the current projected score during the match.\n\nAt match timeout, compare in order:
1. Higher total Control Score wins.
2. If tied, higher remaining Core HP wins.
3. If still tied, higher number of owned regions wins.
4. If still tied, the match is a draw.

Core destruction always takes precedence over timeout scoring.

### 10.2 Time limit

- Hard match cap: **20 minutes** of simulation time.
- At exactly 20:00, all events scheduled for that tick are resolved first; then terminal checks run.
- No command is accepted after the terminal result is recorded.
- Paused time does not count toward the match cap.

## 11. Visibility

- A player always sees its own squads, structures, and regions.
- A player sees neutral regions and their ownership state.
- Enemy squads/structures are visible in a region if the player has a friendly squad or Outpost in that region, or a friendly Ranger in an adjacent region.
- Enemy Core HP is visible only while the Core is vulnerable or the home region is revealed.
- Recon's temporary reveal behavior is fully parameterized in A05.
- The AI follows the same visibility restrictions; it does not receive omniscient state for decisions.

## 12. Deterministic tick and event order

The authoritative simulation uses a **10 Hz fixed tick** (100 ms). One second is 10 ticks; all durations in this document convert to integer ticks.

Within each tick, process phases in this exact order:

1. **Command intake:** sort accepted commands by simulation tick, side ID, then monotonically increasing per-side command sequence. Duplicate sequence numbers are rejected.
2. **Command validation/start:** validate against the phase-start state; deduct costs atomically for successful starts.
3. **Status effects:** expire effects whose end tick has arrived; apply active effect modifiers.
4. **Recruitment/construction:** advance queues and construction timers; resolve completions.
5. **Movement:** advance squad movement and region arrivals.
6. **Capture:** update contested state and capture progress using post-movement positions.
7. **Economy:** apply Core and structure production; clamp at resource caps.
8. **Combat:** collect eligible attacks from the combat phase snapshot, then apply all damage simultaneously.
9. **Destruction/ownership cleanup:** remove defeated squads/destroyed structures; update released slots and ownership consequences.
10. **Objective:** recalculate Core vulnerability and apply eligible Core damage.
11. **Score and terminal checks:** update score accumulators; check Core destruction, then timeout.
12. **Event emission and state hash:** emit ordered events and compute deterministic checkpoint hash when scheduled.

If two events in the same phase compete for the same target/resource:
- Commands are ordered by side ID then command sequence; for MVP, PLAYER sorts before AI.
- A resource spend that succeeds first reduces the balance available to later commands.
- Damage is simultaneous within the combat/objective phase snapshots.
- Entity IDs are stable and tie-breaks always use ascending ID.
- No unordered map/set iteration may affect authoritative results.

## 13. Match lifecycle

States:
`MENU → INITIALIZING → RUNNING ↔ PAUSED → FINISHED → MENU`.

- Initialization creates the deterministic map, both sides, starting structures/squads/resources, and seeded AI state.
- Pause is local-only and freezes all simulation time, timers, cooldowns, capture, production, and match clock.
- Resume continues from the exact prior state.
- A finished match records winner/draw, terminal reason, duration, final Core HP, owned regions, and final score.
- Restart creates a new match with a new seed unless the player explicitly selects a repeat-seed test option.
- Old entities, timers, queues, effects, and events must not leak into the new match.

## 14. Initial balance data summary

These values are the single source for the first implementation data file:

| Parameter | Initial value |
|---|---:|
| Fixed simulation tick | 100 ms (10 Hz) |
| Match cap | 1,200 sec |
| Starting Provisions | 100 |
| Starting Materials | 80 |
| Resource caps | 500 P / 400 M |
| Core HP | 500 |
| Core income | 10 P + 5 M per 10 sec |
| Capture base duration | 20 sec |
| Capture speed per extra friendly squad | +25%, max +100% |
| Forward region score | 5 points / owned forward region at timeout |
| Build slots per region | 2 |
| Maximum structures per side | 4 |
| Maximum active squads per side | 8 |
| Farm | 60 M, 20 sec, +20 P / 10 sec, 120 HP |
| Workshop | 70 M, 25 sec, +10 M / 10 sec, 150 HP |
| Outpost | 45 M, 15 sec, +1 vision, +25% capture speed, 180 HP |
| Guard | 50 P / 15 M, 15 sec, 180 HP, 24 damage / 2 sec |
| Ranger | 45 P / 25 M, 18 sec, 100 HP, 18 damage / 3 sec |
| Raider | 55 P / 20 M, 16 sec, 125 HP, 20 damage / 2 sec |
| Structure damage received | 50% of squad base damage |
| Core damage received | 50% of squad base damage |

## 15. Open tuning questions and test obligations

These are not blockers to defining the first ruleset, but must be measured before balance is called approved:

1. Do initial resources and income produce a meaningful first build/recruitment decision within the first 60–90 seconds?
2. Does the 20-second capture duration make forward expansion meaningful without excessive waiting?
3. Does the 8-squad cap create useful composition choices without making recruitment pointless?
4. Can either side realistically expose and destroy the Core within 10–20 minutes?
5. Does timeout occur too frequently? If so, adjust objective access/damage or score—not arbitrary match speed alone.
6. Do the role multipliers create readable counters without making a single composition dominant?
7. Can the AI use the same rules and still create a credible challenge?

Every tuning run must record seed, rule revision, scenario, result, match duration, winner, terminal reason, and changed parameters.

## 16. Relationship to later specifications

- A05 owns full ability values, targeting, durations, counterplay, and invalidation behavior.
- A06 owns AI strategy, decision cadence, legal action selection, and deterministic priorities.
- A07 owns screen layout, input mapping, command feedback, and responsive behavior.
- B03–B06 own code-level simulation boundaries, schemas, exact command/event types, tick implementation, and replay hashing.
- This document is the authoritative initial gameplay ruleset for A04; later documents may refine only within the A03 MVP boundary and must record any material rule change in `DECISION_LOG.md`.
