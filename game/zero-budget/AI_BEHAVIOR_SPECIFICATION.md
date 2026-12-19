# X12O — AI Behavior Specification (MVP)

- **Document ID:** ZBR-A06
- **Revision:** 0.1
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Provisional deterministic AI policy; ready for simulation implementation, not playtested
- **Parent documents:** `GDD_ZERO_BUDGET_v0.1.md`, `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md`, `GAME_RULES_SPECIFICATION.md`, `TACTICAL_ABILITY_SPECIFICATION.md`
- **Scope:** One offline AI opponent in the four-region MVP

> All thresholds, weights, and timing values below are initial policy parameters. They are not evidence of difficulty balance. Keep them in centralized configuration so they can be tuned without changing the decision engine.

## 1. Purpose and fairness contract

The AI must provide a legible, competent strategic opponent for the first playable release while remaining reproducible in automated simulations.

The AI:
1. Uses the same simulation state transitions, command validators, resource costs, cooldowns, build/recruit rules, movement, combat, capture and victory conditions as the human.
2. Receives only information available to the AI side under A04 visibility rules. It cannot inspect hidden player squads, structures, orders, resources, cooldowns, or queues.
3. Has no bonus resources, reduced costs, shorter production times, extra squads, faster ticks, privileged command acceptance, or hidden combat modifiers.
4. Cannot issue commands that bypass A04/A05 validation.
5. Does not read the player's future commands or infer hidden state from internal simulation objects.
6. Produces the same decisions from the same AI-visible observation, own state, configuration, and decision tick.
7. Uses deterministic tie-breaks; no random numbers, random seeds, or runtime-dependent iteration order are used in MVP.

The AI is an opponent policy, not a second simulation authority. The simulation remains authoritative.

## 2. Decision architecture

The AI is divided into five deterministic stages:

1. **Observe:** construct a side-limited observation from the authoritative state and A04 visibility.
2. **Assess:** update strategic estimates using only current and previously observed information.
3. **Generate:** enumerate legal candidate commands for the current observation.
4. **Rank:** score candidates using the priority and tie-break rules in this document.
5. **Issue:** submit a bounded set of commands through the same command interface as the human.

The AI must not mutate state directly. Candidate generation and ranking are pure functions. Only accepted commands can change the simulation.

### 2.1 Observation boundary

The AI may read:
- Its own current resources, Core HP, squads, structures, build slots, queues, cooldowns and active effects.
- Region ownership and public map connectivity.
- Visible hostile squads and structures under A04.
- Previously observed enemy information stored in its own observation memory, clearly marked as stale.
- Match clock, currently visible capture/contest state, and public terminal/scoring information.

The AI may not read:
- Current hidden enemy entity positions, HP, types, orders, or queues.
- Enemy resource balances, ability cooldowns, or active effects not revealed by the rules.
- Hidden enemy state through entity lists, debug data, or direct references.
- Future human inputs or any state after the current decision tick.

Previously observed information may be retained only as a last-known record with an observation tick. It must never be treated as currently visible or targetable when A04 requires current visibility.

### 2.2 Decision cadence

- Simulation tick remains A04's fixed 10Hz (100ms).
- AI strategic decision cycle runs once every **10 simulation ticks (1 second)**.
- Immediate safety reevaluation may run at the next decision cycle after a visible critical event; it does not create an extra command outside the command budget.
- AI does not need to issue a command every cycle. No-op is a valid decision.
- The AI never pauses or slows the simulation while thinking.

The one-second cadence is a provisional compromise between responsiveness, deterministic behavior, and low CPU use.

## 3. Strategic model and priorities

The AI maintains one primary strategic intent at a time, with optional supporting intents. Primary intent is recalculated each decision cycle; an existing intent is retained when its score is within the hysteresis margin described below, preventing constant target switching.

Priority order, from highest to lowest:

1. **Prevent immediate defeat:** respond to a visible hostile force threatening an exposed Core or to a home region at imminent risk of capture.
2. **Secure or recover home:** remove visible attackers, restore home ownership, and restore Core protection under A04.
3. **Exploit a safe victory opportunity:** if the enemy Core is visibly vulnerable and a legal attack can be made, prioritize it.
4. **Defend a threatened forward region:** contest or recapture a region when doing so protects an important route, production structure, or timeout score.
5. **Expand:** capture neutral forward regions, preferring routes that preserve access to both forward regions.
6. **Establish economy and production:** build missing Farms/Workshops or recruit squads when resources, slots, caps, and strategic timing permit.
7. **Improve force composition and positioning:** use available squad roles to cover weaknesses and maintain a credible home defense.
8. **Use tactical abilities:** activate only when the ability's defined tactical trigger and legal target conditions are satisfied.
9. **Avoid waste:** do not issue redundant moves, repeatedly replace equivalent orders, or spend resources on low-value actions near timeout.

This order is a priority hierarchy, not an unconditional script. A legal immediate Core attack outranks optional expansion; a routine Farm order never delays an urgent home defense.

## 4. Region valuation and intent selection

Each region receives a deterministic strategic value from observable features:

- **Home safety:** very high weight for the AI home region, especially when hostile presence is visible.
- **Core access:** high value for a forward region that provides a shortest path toward a visibly exposed enemy home.
- **Capture opportunity:** positive value for a neutral or enemy-owned region that can be captured with available squads.
- **Economic value:** positive value for a region containing a visible functioning Farm or Workshop that can legally be captured.
- **Defensive value:** positive value for a region adjacent to AI home or an important owned production region.
- **Current commitment:** small positive retention value for the current primary target, unless the target becomes invalid or urgent defense overrides it.
- **Travel cost:** subtract value for required movement edges and estimated travel time.
- **Visible threat:** subtract value when visible hostile forces outnumber or counter the available AI force.
- **Timeout value:** include the A04 +5 score for each owned forward region when the match is approaching its time cap.

All weights are integer configuration values. The scoring implementation must use integer arithmetic and stable feature ordering.

### 4.1 Intent hysteresis

To prevent oscillation:
- Keep the current valid primary intent if its score is within **10%** of the best candidate score (integer comparison).
- Switch immediately if the current intent becomes illegal, its target is destroyed/recaptured, the target is no longer actionable, or a higher-priority emergency appears.
- Re-evaluate path and target validity each decision cycle.
- Never preserve an intent by issuing invalid commands.

The 10% margin is provisional and must be tested for both responsiveness and stability.

### 4.2 Initial opening policy

The opening policy is not a fixed timed build order. It is a set of state-based goals:
- Send an available squad toward a neutral forward region when doing so does not leave the AI home without a reasonable defense.
- Prefer splitting the initial Guard and Ranger only when the visible threat and map state support it; otherwise keep them together to avoid losing isolated squads.
- Avoid starting an unaffordable or strategically unnecessary structure.
- Do not recruit merely because a Workshop is idle; recruit when the active squad count, composition, available resources, and remaining match time justify it.

The AI must not know or react to the human's hidden opening plan.

## 5. Force management and squad orders

### 5.1 Defense reserve

- The AI attempts to retain at least **one living squad** in its home region or on a legal immediate return route when visible threats justify a reserve.
- If a visible hostile squad enters AI home, home defense becomes the primary intent until the threat is removed or home is no longer legally threatened.
- If the Core is exposed, all available eligible defenders prioritize removing attackers or recapturing home; ordinary expansion is suspended.
- A squad is not considered a defender merely because it has a stale last-known position in home.

This is a strategic preference, not a hard lock: if the AI has no current home threat and a safe capture opportunity exists, it may move forces forward.

### 5.2 Expansion assignment

- Assign squads to capture neutral/hostile regions using shortest paths from A04.
- Prefer the region with the highest strategic value; ties resolve by region ID ascending.
- Avoid sending multiple squads to a region already being captured at a sufficient rate unless extra force is justified by visible enemy threat or the need to defend it.
- Do not send a squad through a hostile-occupied region as if it were empty.
- Reassess assignment when ownership, contest status, visible threats, or squad availability changes.

### 5.3 Role-aware use

- **Guard:** preferred for holding contested same-region fights and protecting home/structures.
- **Ranger:** preferred for support from adjacent regions, scouting through its A04 visibility, and attacking eligible targets at range.
- **Raider:** preferred for faster movement and focused same-region pressure when recruited and available.
- Role preferences never override actual target eligibility, current HP, A04 matchup multipliers, or legal attack range.

### 5.4 Order stability

- Do not resend an order if the squad already has the same valid order and destination/target.
- Replace an order only when its target becomes invalid, a higher-priority intent requires it, or a better candidate exceeds the current assignment by the hysteresis margin.
- Attack orders require a currently legal visible target. If target visibility is lost, the AI may continue only under the A04 rules for a previously accepted target; it cannot acquire new hidden information.
- Hold/Defend is preferred for squads assigned to protect home or a valuable owned region when no immediate pursuit is warranted.
- Retreat uses the A04 nearest-owned-region rule and its deterministic path tie-break.

## 6. Economy, construction and recruitment policy

### 6.1 Resource reserve

The AI uses the same P/M caps and costs as the player. It tracks planned spending only for its own candidate decisions; it cannot reserve or spend resources outside accepted commands.

Provisional minimum reserve targets:
- **35 P** for potential tactical response.
- **25 M** for potential tactical response.
- Do not start optional recruitment/construction if doing so would leave the AI unable to afford an urgent known defensive action, unless the action is not currently legal or its target is not valid.

These reserves are decision heuristics, not protected resources. A valid emergency may spend below them.

### 6.2 Farms and Workshops

- Build a Farm when expected Provisions income is a limiting factor for planned recruitment/abilities and a legal owned slot exists.
- Build a Workshop when Materials income or recruitment throughput is limiting, or no functioning owned Workshop can produce the needed squads.
- Do not build a duplicate production structure solely because a slot is free.
- Consider remaining match time: do not start a structure if its completion and expected benefit cannot reasonably matter before timeout.
- A captured working structure is included in economy assessment only after it is owned and functioning under A04.
- Do not build an Outpost unless its vision/capture benefit is useful for a currently contested or strategically valuable region.

### 6.3 Recruitment

- Respect A04 active squad cap, Workshop queues, costs, and completion time.
- Prefer a Guard when home defense or durable holding is weak.
- Prefer a Ranger when the AI needs visible adjacent-region support or lacks ranged coverage.
- Prefer a Raider when additional mobile pressure or faster reinforcement is valuable.
- Do not queue a squad whose expected completion is after the match terminal time.
- Do not overproduce one role when current composition already covers the relevant need.
- Recruitment decisions are based only on visible enemy composition and own force state.

All thresholds and composition targets remain provisional.

## 7. Tactical ability policy

The AI uses the exact A05 validator, costs, cooldowns, target rules, durations, stacking rules, and effects. It never receives a special AI-only version of an ability.

### 7.1 Rally

Consider Rally only when:
- A legal target region contains at least one living AI squad.
- A visible combat engagement is active or expected to begin immediately.
- The number/value of affected friendly squads makes the cost worthwhile.
- The effect is not already active and the shared cooldown is ready.

Prefer a region with multiple friendly squads engaged in a consequential fight. Do not activate during routine travel, safe capture, or when no squad can benefit.

### 7.2 Fortify

Consider Fortify only when:
- A legal friendly squad target is visible to the AI (own squads are always visible).
- The target is currently taking squad damage or is expected to receive an attack before the effect expires.
- The target's survival has strategic value, such as defending home, holding a forward region, or protecting an attack on an exposed Core.
- Fortify is not already active on that squad.

Prefer a threatened high-value squad, not automatically the lowest-HP squad if it is not in danger.

### 7.3 Recon

Consider Recon only when:
- The selected region is within A05 range.
- Information in that region can change an immediate decision, such as whether to commit a force, defend, or attack.
- The region is not already covered by an active Recon effect.
- The cost does not undermine an urgent known defense.

Do not use Recon on a region with no plausible strategic relevance or when the AI already has sufficient visibility.

### 7.4 Disrupt

Consider Disrupt only when:
- The target is a currently visible hostile completed Farm or Workshop and meets A05 range/eligibility.
- Suppressing its production or queue has meaningful strategic value before the effect expires.
- The target is not already disrupted.
- The AI can afford the cost without abandoning a higher-priority defense.

Prefer a Workshop when its visible/known production impact is strategically important; otherwise consider a Farm when Provisions income is a clear pressure point. The AI does not know the opponent's hidden resource balance or queue unless exposed by an allowed rule; it must not fabricate that knowledge.

### 7.5 Ability selection order

When multiple abilities are legal in one decision cycle, evaluate in this order:
1. Fortify for an urgent threatened defender.
2. Rally for a consequential active engagement.
3. Disrupt for a high-value visible production target.
4. Recon when information is necessary for a near-term commitment.

This order is subordinate to the strategic emergency hierarchy. Only one ability activation may be issued per AI decision cycle in MVP.

## 8. Command budget and action limits

Per one-second decision cycle, the AI may issue at most:
- **2 squad order commands** (a multi-squad command counts as one command but each squad is independently validated as in A04).
- **1 economy command** (one construction or one recruitment order).
- **1 tactical ability command**.
- **4 total accepted command attempts** across all categories; rejected attempts count toward the attempt budget.

The total cap takes precedence if category caps would allow more than four attempts. The AI may issue fewer or zero commands.

Additional rules:
- Commands are generated from one observation snapshot and sorted by category priority: emergency squad defense, Core opportunity, region capture/defense, economy, ability; the A05 ability priority is used within the ability category.
- Stable ordering within a category uses target type, target ID, then command type ID.
- A command accepted earlier in the cycle can make a later candidate invalid; later validation handles this normally and rejects it without cost/state mutation.
- The AI does not retry a rejected command in the same decision cycle.
- No command queue is allowed to accumulate stale actions across decision cycles.

This budget prevents command spam and limits CPU work while leaving the AI responsive enough for the MVP.

## 9. Timeout and endgame policy

As the 20-minute A04 hard cap approaches:
- Recalculate the value of forward-region ownership using the exact A04 Control Score formula.
- Prioritize a safe capture/recapture when it can change the timeout result.
- Avoid starting Farms, Workshops, or recruitment that cannot complete and influence the result before timeout.
- Preserve Core HP and functioning structures when scores are close.
- If the enemy Core is visibly exposed and can be legally attacked before timeout, prioritize that win condition over score farming.
- Do not take reckless actions based on hidden enemy state.
- At terminal state, issue no further commands.

Provisional endgame bands for evaluation:
- **More than 180 seconds remaining:** normal strategy.
- **60–180 seconds remaining:** favor actions with payoff before timeout.
- **Less than 60 seconds remaining:** favor immediate score, Core pressure, and home defense; avoid long-payback investments.

These bands are configuration values and require simulation tuning.

## 10. Determinism and reproducibility

The following are mandatory:
- No random selection, random tie-breaks, time-of-day inputs, network-dependent decisions, or nondeterministic collection iteration.
- All candidate lists are sorted by stable IDs before scoring/tie-breaking.
- All scores use integer or fixed-point arithmetic.
- Any division has an explicitly specified rounding rule.
- Same observation + same AI memory + same configuration + same decision tick must produce the same ordered command list.
- AI memory is serialized in replay/snapshot data or deterministically reconstructed from prior observation events.
- AI memory must not contain hidden simulation state.
- The AI decision version and configuration version are recorded in match metadata/replay.
- State hash includes authoritative AI commands and any AI memory that can affect future decisions; presentation-only debug text is excluded.

Recommended stable tie-break sequence:
1. Higher strategic priority class.
2. Higher integer candidate score.
3. Lower estimated travel time.
4. Lower target region/entity ID.
5. Lower squad entity ID.
6. Lower command type ID.

No dependence on object insertion order, platform locale, or floating-point behavior is permitted.

## 11. Failure handling and fallback

If no valid candidate exists:
- Issue no command and wait for the next decision cycle.
- Do not invent a target, issue an invalid command repeatedly, or spend resources to force activity.

If a command is rejected:
- Record the rejection reason in AI diagnostics.
- Do not spend resources or start cooldown (A04/A05).
- Remove or recompute the candidate on the next decision cycle.
- Do not retry the same unchanged candidate on every tick; retain a deterministic suppression key until its relevant precondition changes.

If the observation is incomplete or inconsistent:
- Fail closed: issue no commands for the affected candidate category.
- Preserve the last valid intent only if its target remains verifiably legal.
- Emit a deterministic diagnostic event; do not crash or mutate match state.

## 12. Difficulty and fairness

MVP ships with one baseline difficulty profile only. Difficulty must not be implemented by granting hidden resources, cheating visibility, reducing cooldowns, speeding up AI units, or increasing command budget.

Future difficulty profiles may change only policy-level parameters such as:
- strategic score weights,
- intent hysteresis,
- ability-use thresholds,
- reserve targets,
- tolerance for risk,
- decision cadence within a documented fair range.

Any future profile must continue to use the same game rules, legal actions, visibility, costs, and simulation tick. It must be separately playtested for fairness and must not be presented as implemented in MVP.

## 13. Required tests and acceptance criteria

The AI specification is ready for implementation only when the following tests are planned and later pass:

### Fairness and information
- AI cannot observe hidden enemy squads, structures, HP, orders, resources, cooldowns, or queues.
- Stale last-known information cannot be used as a current target or exact current state.
- AI commands pass through the same validators as human commands.
- AI receives no resource, timing, production, vision, or command-budget advantage.

### Strategy and legality
- AI defends home when a visible threat makes it urgent.
- AI recognizes and prioritizes a legal exposed-Core opportunity.
- AI captures neutral regions without endlessly duplicating capture assignments.
- AI respects squad caps, queue caps, build slots, resource caps, and match time.
- AI does not start work that cannot complete before terminal time.
- AI does not spam unchanged orders or retry rejected actions every cycle.

### Abilities
- Every ability follows A05 target, cost, cooldown, duration, and overlap rules.
- AI does not use an ability without its specified tactical trigger.
- At most one ability activation is attempted per decision cycle.

### Determinism and stability
- Replaying the same input and observation history yields the same AI command sequence and state hashes.
- Candidate ordering and tie-breaks are stable across runs.
- AI produces no invalid-state transition, softlock, or command storm in batch simulation.
- AI can legally choose no action when no useful command exists.

### MVP evaluation gates
- Run at least **30 AI-vs-AI matches** and **10 scripted human-command-vs-AI matches** under A03 Gate B.
- Record match duration, winner/draw, Core HP, region ownership, resource use, command count, ability use, rejected commands, and state-hash divergence.
- No match may end in a simulation softlock or invalid state.
- Balance/difficulty claims require human playtests under A03 Gate C; passing deterministic tests alone does not establish fun or fairness.

## 14. Traceability and next step

- A03 MVP-008 requires an AI opponent capable of legal strategic decisions.
- A03 MVP-009 requires AI use of the four tactical abilities under the same rules.
- A04 is authoritative for game rules, visibility, movement, economy, combat, Core, timeout and phase order.
- A05 is authoritative for ability costs, targets, effects, cooldowns, invalidation and events.
- **Next:** A07 — UI/UX Specification, defining battlefield layout, information hierarchy, controls, responsive behavior, accessibility, and player feedback.

## 15. Open balance questions (not blockers for implementation)

These values must remain centralized and should be tuned by automated matches:
- Strategic region-value weights.
- The 10% intent hysteresis margin.
- Reserve targets of 35 P / 25 M.
- Role composition preferences.
- Threat and ability activation thresholds.
- Endgame time bands.
- Decision cadence and command budgets if performance or play quality indicates a change.

Do not resolve these by granting the AI hidden advantages.
