# X12O — Tactical Ability Specification (MVP)

- **Document ID:** ZBR-A05
- **Revision:** 0.1
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Provisional first playable specification; not implemented or playtested
- **Parent documents:** `GDD_ZERO_BUDGET_v0.1.md`, `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md`, `GAME_RULES_SPECIFICATION.md`
- **Scope:** Four visible tactical abilities for the offline 1 human vs 1 deterministic AI MVP.

> All numeric values below are initial balance hypotheses. They must be centralized as data and tuned using recorded simulation scenarios. This document defines behavior, not evidence of balance.

## 1. Authority and design constraints

1. This document is authoritative for detailed behavior of Rally, Fortify, Recon, and Disrupt. Where A04 §9 only gives an interaction boundary, A05 supplies the detailed rule.
2. Abilities are four fixed, always-visible controls. There is no card draw, hand, deck, inventory, unlock, random offer, or hidden ability.
3. Abilities supplement ordinary commands. Movement, recruitment, construction, capture, and normal combat do not require ability activation.
4. The simulation is authoritative. UI timers and visual effects never determine cost, target eligibility, duration, or effect.
5. Each side has one independent cooldown timer per ability. A side cannot activate the same ability again until its cooldown expires, even if the previous effect ended early.
6. An ability command is atomic: validate ownership, target, range, resource balance, and cooldown first; if any check fails, reject with no resource deduction, no cooldown, and no effect.
7. On successful activation, deduct the full cost and start the cooldown in the command-intake phase. The effect becomes active immediately for subsequent phases of that same tick.
8. No ability can create squads, structures, resources, capture progress, Core HP, or additional ability charges.
9. No ability changes the four-region map, the two-resource economy, the three squad roles, or the three buildable structures.
10. All target selection and effect expiration use stable entity IDs and deterministic tick ordering. No random chance is used.

## 2. Shared activation and timing rules

### 2.1 Cost and cooldown table

| Ability | Provisions | Materials | Cooldown | Effect duration |
|---|---:|---:|---:|---:|
| Rally | 35 | 10 | 45 sec | 8 sec |
| Fortify | 25 | 20 | 50 sec | 8 sec |
| Recon | 20 | 15 | 40 sec | 10 sec |
| Disrupt | 30 | 25 | 60 sec | 10 sec |

At 10 simulation ticks per second, cooldown and duration values convert directly to integer tick counts. The table values are provisional.

### 2.2 Command validation order

For every ability command, validate in this order:

1. Match is active and issuing side is a participant.
2. Ability identifier is one of the four defined abilities.
3. That side's cooldown for this ability is zero.
4. Target ID and target type exist and are currently valid.
5. Target ownership, region, range, and visibility requirements are met.
6. The side can afford both resource costs.
7. No conflicting active instance exists for the same ability and target under §3–§6.

If any validation fails, return one stable rejection reason and leave all authoritative state unchanged. Validation does not partially spend one resource.

### 2.3 Tick semantics

- Commands are processed in the A04 command-intake phase using the deterministic command order defined by the simulation.
- A successful ability effect is installed before the status-effect phase, so it can affect later phases in the activation tick.
- Duration is measured in simulation ticks, not wall-clock time or rendered frames.
- An effect activated at tick T with duration D is active for ticks T through T+D−1 and expires before status effects are applied at tick T+D.
- Cooldown begins at successful activation tick T. It becomes available when the configured cooldown tick count has elapsed.
- Pausing the match freezes ability duration and cooldown because simulation ticks stop.
- A match-ending result removes all active ability effects and cooldown state as part of match cleanup.

### 2.4 Shared stacking policy

- Effects from the same ability do not stack on the same target.
- An activation cannot refresh or extend an already active effect on the same target; it is rejected as `EFFECT_ALREADY_ACTIVE` and spends nothing.
- Effects from different abilities may coexist if their target rules allow it.
- Percent modifiers are applied in a fixed order and are clamped by the explicit limits in this document.
- No effect can reduce an attack interval below 1 simulation tick or reduce incoming damage below 1 when positive damage is otherwise due, except where an ability explicitly prevents a non-damage event (none do).
- Effects do not transfer to the opposing side when a region or structure changes owner. Target-bound effects end if the target ceases to be eligible.

## 3. Rally — coordinated assault

### 3.1 Purpose and activation

Rally briefly improves the attack cadence of friendly squads gathered in one region.

| Property | Rule |
|---|---|
| Target | A region ID |
| Eligibility | Region contains at least one living squad owned by the activating side |
| Range | Any region containing a friendly squad; no extra adjacency requirement |
| Cost | 35 P + 10 M |
| Cooldown | 45 sec |
| Duration | 8 sec |

### 3.2 Effect

- At activation, create a Rally effect on the selected region.
- Every friendly living squad in that region receives **20% faster attack cadence** while the effect is active.
- Convert attack interval to ticks using integer arithmetic: `max(1, ceil(baseIntervalTicks × 80 / 100))`.
- The modifier affects squad-versus-squad, squad-versus-structure, and squad-versus-Core attacks, but does not change base damage.
- Squads entering the region while Rally is active receive the remaining effect automatically.
- Squads leaving the region immediately lose the effect. Returning squads regain it only if the same region effect is still active.
- Rally does not accelerate movement, recruitment, construction, capture, or resource production.

### 3.3 End and counterplay

The effect ends on duration expiry, match end, or if the region no longer contains any living friendly squad. Enemy squads can contest or defeat the rallied squads normally; Rally grants no damage resistance, immunity, or target-priority override.

## 4. Fortify — focused protection

### 4.1 Purpose and activation

Fortify protects one friendly squad from incoming squad damage for a short window.

| Property | Rule |
|---|---|
| Target | One friendly living squad ID |
| Eligibility | Target belongs to activating side and is not defeated |
| Range | Any region currently containing the target; no separate caster required |
| Cost | 25 P + 20 M |
| Cooldown | 50 sec |
| Duration | 8 sec |

### 4.2 Effect

- The selected squad receives **30% reduction to incoming squad damage** while Fortify is active.
- For each incoming damage packet, calculate normal A04 damage first, then apply `max(1, floor(normalDamage × 70 / 100))`.
- The modifier applies to squad attacks only. It does not reduce damage to structures or Cores, and it does not prevent capture, reveal, suppression, movement, or other non-damage effects.
- Fortify follows the target squad if it moves between regions.
- The effect does not restore HP and cannot raise HP above its current value.

### 4.3 End and counterplay

Fortify ends on duration expiry, target defeat/removal, match end, or if target ownership changes (ownership should not normally change for squads). Enemy attacks continue to resolve normally with reduced damage. A second Fortify on the same squad while active is rejected; it cannot refresh or stack.

## 5. Recon — temporary intelligence

### 5.1 Purpose and activation

Recon reveals hostile forces and structures in one selected region for a short period.

| Property | Rule |
|---|---|
| Target | One region ID |
| Eligibility | At least one friendly living squad is in the target region or an adjacent region |
| Range | Graph distance of 0 or 1 from any friendly living squad |
| Cost | 20 P + 15 M |
| Cooldown | 40 sec |
| Duration | 10 sec |

### 5.2 Effect

- The activating side receives temporary visibility of all hostile squads and hostile structures currently in the target region.
- Newly entering hostile squads and newly appearing hostile structures in that region are revealed while Recon remains active.
- Recon reveals entity identity, type, current HP band, and region presence; it does not reveal the opponent's resources, command queue, future orders, cooldowns, or hidden state elsewhere.
- Recon does not reveal the hostile Core unless the Core is already visible under A04 Core/objective UI rules.
- Recon does not grant attack range, line-of-sight beyond A04, ownership, capture progress, or permission to issue an otherwise illegal command.
- Normal A04 visibility resumes immediately when Recon expires.

### 5.3 Overlap and counterplay

- One Recon effect per side per region may be active at a time. Activating Recon again on that region while active is rejected and does not refresh it.
- Recon effects on different regions may overlap, subject to the single shared Recon cooldown.
- The opponent cannot dispel Recon in the MVP. Its counterplay is to reposition, avoid exposing valuable forces, or use the revealed information to bait a commitment; no hidden-information rule is bypassed outside the selected region.

## 6. Disrupt — production interference

### 6.1 Purpose and activation

Disrupt temporarily disables the production function of one visible hostile economic structure.

| Property | Rule |
|---|---|
| Target | One hostile Provision Farm or Workshop ID |
| Eligibility | Target is completed, hostile-owned, not destroyed, and currently visible to the activating side |
| Range | Target is in the same region as, or one adjacent region from, at least one friendly living squad |
| Cost | 30 P + 25 M |
| Cooldown | 60 sec |
| Duration | 10 sec |

### 6.2 Effect

- A disrupted Farm produces zero Provisions for the duration.
- A disrupted Workshop produces zero Materials for the duration and pauses its active recruitment queue; queue progress does not advance while disabled.
- A paused recruitment queue resumes from its preserved remaining time when Disrupt ends, provided the Workshop still exists and remains owned by the recruiting side.
- Disrupt does not cancel a queue, refund its cost, destroy the structure, change ownership, or block construction in the region.
- Disrupt does not affect Outposts, Cores, squads, Core income, storage caps, existing resource balances, or production from other structures.
- A disrupted structure remains targetable and can still be captured with its region or destroyed under A04 rules.

### 6.3 End, invalidation, and counterplay

- Disrupt ends on duration expiry, target destruction/removal, match end, or if the target is no longer hostile to the activating side.
- If ownership changes during the effect, suppression ends immediately; the new owner receives normal structure function on the next applicable economy/production phase.
- Only one Disrupt effect may be active on a given structure. A repeat activation against that structure is rejected without cost or cooldown.
- The defender can respond by protecting the structure, contesting/capturing the region, or destroying the attacking squad presence. No ability can extend the disruption automatically.

## 7. Target invalidation and simultaneous events

1. Target validity is checked at command acceptance, not inferred from a stale UI selection.
2. If two commands in the same tick attempt to apply the same non-stackable effect to the same target, the first valid command in the established deterministic command order succeeds; later commands are rejected as `EFFECT_ALREADY_ACTIVE` or `TARGET_INVALID`.
3. If a target is destroyed in the combat phase, target-bound effects are removed during the same tick's destruction/ownership cleanup phase.
4. If a region changes owner, Rally and Recon effects owned by the former region owner are removed immediately during ownership cleanup. Fortify follows its squad and is unaffected by region ownership alone. Disrupt ends if the target is no longer hostile.
5. A command targeting an entity destroyed earlier in the same tick is rejected.
6. If a duration expires on the same tick as a combat or economy event, expiration occurs in the status-effect phase before those later phases; the effect does not modify that tick's later event.
7. No ability can reverse a completed capture, resurrect a defeated squad, restore a destroyed structure, or undo an already resolved attack.

## 8. AI behavior contract

- AI uses the same command interface, costs, cooldowns, target validation, visibility, and effect limits as the human player.
- AI may activate an ability only when its own deterministic evaluation policy selects a legal, currently affordable action.
- AI cannot inspect hidden enemy entities or state unless Recon/A04 visibility makes them visible.
- AI must not activate abilities merely because a cooldown is ready; it should have a concrete legal target and a defined tactical reason.
- AI command frequency is bounded by the A06 decision cadence and per-tick command budget.
- The exact priorities, thresholds, and tie-breaks belong to A06; this section does not prescribe an AI strategy.

## 9. UI and player feedback

Each ability is always visible in the match interface and shows:
- Name and concise effect summary.
- P/M cost.
- Remaining cooldown as a numeric countdown or progress indicator.
- Whether it is currently affordable.
- Whether a valid target is selected.
- Clear disabled state and a short reason, such as `NOT_ENOUGH_PROVISIONS`, `NOT_ENOUGH_MATERIALS`, `COOLDOWN_ACTIVE`, `NO_VALID_TARGET`, `TARGET_NOT_VISIBLE`, `OUT_OF_RANGE`, or `EFFECT_ALREADY_ACTIVE`.

On successful activation:
- Deducted costs are reflected immediately.
- Cooldown begins immediately.
- The affected region/entity receives a distinct but readable effect marker and remaining-duration indicator.
- The event log records side, ability, target ID, activation tick, and expiry tick.

On rejection:
- No resource or cooldown UI changes occur.
- The player receives a stable reason code and short human-readable explanation.
- A rejected command is recorded in diagnostics/replay input as a rejected action, but does not mutate gameplay state.

Essential feedback must not rely on color alone; use text/icon/shape plus color where useful.

## 10. Required deterministic events

The simulation should emit stable events for:
- `ABILITY_ACTIVATED`
- `ABILITY_REJECTED`
- `ABILITY_EFFECT_STARTED`
- `ABILITY_EFFECT_EXPIRED`
- `ABILITY_EFFECT_CANCELLED`
- `STRUCTURE_DISRUPTED`
- `STRUCTURE_RESTORED`
- `REGION_RECON_REVEAL_STARTED`
- `REGION_RECON_REVEAL_ENDED`

Each event includes the simulation tick, side ID, ability ID where relevant, target ID, and a stable reason code where relevant. Events are emitted in deterministic phase order and stable target-ID order. Event presentation must not feed back into simulation state.

## 11. A04 integration and phase order

A05 does not change A04's phase order. The ability system integrates as follows:

| A04 phase | A05 behavior |
|---|---|
| Command intake / validation | Validate ability command, deduct cost atomically, start cooldown, install effect |
| Status effects | Expire effects whose end tick has been reached; expose active modifiers/visibility/suppression |
| Recruitment / construction | Disrupted Workshop queue pauses; no other ability changes these phases |
| Movement | No ability modifies movement |
| Capture | No ability modifies capture speed or ownership |
| Economy | Disrupted Farm/Workshop production is suppressed |
| Combat | Rally modifies eligible attack interval; Fortify modifies incoming squad damage |
| Destruction / ownership cleanup | Remove effects whose targets are destroyed or no longer eligible |
| Objective / score / terminal | No direct ability effect; normal Core and timeout rules apply |
| Event emission / hash | Emit deterministic ability events and include active effects/cooldowns in authoritative state hash |

## 12. Balance and verification requirements

The first implementation must include tests for:
- Every ability's exact cost, cooldown, duration, target type, range, and eligibility.
- Underfunded activation and cooldown rejection with zero state mutation.
- Successful activation taking effect in the correct tick and expiring on the exact boundary.
- Pause/resume preserving remaining cooldown and duration.
- Duplicate effect rejection and cross-ability coexistence.
- Target destruction, region ownership change, and target invalidation cleanup.
- Rally attack interval rounding; Fortify damage rounding; Recon visibility boundaries; Disrupt production and recruitment pause/resume.
- Same-tick command ordering and deterministic replay/hash stability.
- Human and AI use of the same validation path.

No ability is considered balanced or accepted merely because its document exists. Balance review follows automated scenarios and human playtests under A03 exit gates.

## 13. Traceability and next step

- A03 MVP-009 requires all four abilities to validate target, cost, cooldown, duration, and effect.
- A04 remains the authority for baseline economy, movement, combat, Core, timeout, and simulation phase order except where this document gives a more specific ability rule.
- **Next:** A06 — AI Behavior Specification, covering decision cadence, strategic priorities, legal action generation, ability evaluation, command budgets, and deterministic tie-breaks.
