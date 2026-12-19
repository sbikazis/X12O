# X12O — Zero-Budget Work Plan and Previous-Step Mapping

- **Revision:** ZBR-001
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Active execution plan
- **Authority:** `REDESIGN_CHARTER.md` and owner full redesign authorization

## 1. What happens to the previously agreed steps?

The previous STEP 01–06 work is not discarded wholesale. It is classified as follows:

| Previous work | Disposition | Reason / next action |
|---|---|---|
| STEP 01 — extract GDD requirements | Reuse as source material; re-extract against GDD-ZB-0.1 | The old requirements assumed Unity/mobile-first and the larger Baseline-1 scope. |
| STEP 02 — repository audit and reuse matrix | Keep as historical audit; refresh for browser-first architecture | Legacy NEXUS code remains preserved but is not the X12O runtime. |
| STEP 03 — system architecture | Supersede the Unity/C#/Nakama/Firebase proposal | Replace with TypeScript simulation, browser client, static hosting, and later optional server-authoritative rooms. |
| STEP 04 — repository structure | Rework for TypeScript monorepo boundaries | Preserve old Flutter and Worker roots; isolate new X12O work. |
| STEP 05 — contracts, commands, events, state/snapshot model | Reuse concepts, rewrite schemas | Determinism, commands, events, replay and state snapshots remain valuable, but their old C# assumptions are replaced. |
| STEP 06 — workstation/tool audit | Keep as evidence; no Unity setup | The 2011 Mac cannot run the selected Unity toolchain. New work should be browser/GitHub/hosted-CI compatible. |

## 2. New execution sequence

### Workstream A — Design baseline
1. **A01 — GDD v0.1:** establish product vision, MVP, rules, content boundaries, UX and release path.  
   Status: Draft committed; verified by re-fetch.
2. **A02 — Requirements catalogue:** convert every GDD rule into a uniquely identified, testable requirement.  
   Status: Complete — 70+ traceable requirements committed.
3. **A03 — MVP scope and acceptance criteria:** define exact included/excluded functionality and measurable completion conditions.  
   Status: Complete — `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md` committed; numeric gameplay balance remains provisional for A04–A06.
4. **A04 — Game rules specification:** formalize region capture, economy, structures, squad orders, combat, Core and victory.  
   Status: Complete — `GAME_RULES_SPECIFICATION.md` committed; first numeric ruleset is provisional pending simulation evidence.
5. **A05 — Tactical ability specification:** define all four MVP abilities, targets, costs, cooldowns, counterplay and invalidation.  
   Status: Complete — `TACTICAL_ABILITY_SPECIFICATION.md` committed; all numeric values remain provisional pending simulation evidence.
6. **A06 — AI behavior specification:** define legal actions, strategic priorities, decision cadence, command budgets, ability evaluation, and deterministic tie-breaks.  
   Status: Complete — `AI_BEHAVIOR_SPECIFICATION.md` committed; deterministic policy and fairness rules are provisional pending simulation and playtests.
7. **A07 — UI/UX specification:** screens, battlefield layout, controls, responsive behavior, accessibility and feedback states.  
   Status: Complete — `UI_UX_SPECIFICATION.md` committed; layout and interaction rules are provisional pending visual design and usability testing.
8. **A08 — Visual identity brief:** original 2D/2.5D style, color/shape language, asset budget and production rules.  
   Status: Complete — `VISUAL_IDENTITY_BRIEF.md` committed; visual direction, four-region composition, Core/building/squad silhouettes, palette, typography, motion, $0 asset pipeline, performance, accessibility, and IP/licensing policy documented. Visual prototype and QA remain pending.

### Workstream B — Technical foundation
9. **B01 — Repository and package structure:** isolated new application without modifying legacy NEXUS roots.  
   Status: Next — begin by inspecting the current branch tree and defining the safest additive application boundary.
10. **B02 — Technology/toolchain lock:** Node/TypeScript/browser/CI versions pinned to versions supported by free hosted tooling; do not require local installs.
11. **B03 — Simulation architecture:** pure deterministic TypeScript package and boundaries.
12. **B04 — Data model and schemas:** entities, IDs, commands, events, state serialization and content definitions.
13. **B05 — Tick and ordering rules:** fixed-step timing, phase order, command ordering, tie-breaks and overflow policy.
14. **B06 — Replay and determinism:** stable serialization, state hashes, replay format and regression fixtures.
15. **B07 — Test strategy:** unit, property, simulation, AI batch, browser and performance test layers.
16. **B08 — Free-tier service risk review:** static hosting now; optional online room design later, with explicit quota and billing guardrails.

### Workstream C — Implementation gates (not started)
17. **C01 — Headless simulation foundation.**
18. **C02 — Map, regions and capture.**
19. **C03 — Economy and structures.**
20. **C04 — Squads, movement and combat.**
21. **C05 — Core, victory and match lifecycle.**
22. **C06 — AI opponent and batch simulation.**
23. **C07 — Browser battlefield and controls.**
24. **C08 — Tactical abilities and feedback.**
25. **C09 — Playable vertical slice and human playtest.**
26. **C10 — Online room prototype, only after offline slice validates.**
27. **C11 — Public web release and optional compliant support experiment.**

## 3. Current progress snapshot

| Item | Status | Evidence |
|---|---|---|
| Dedicated redesign branch | Complete | `zero-budget-redesign` |
| Zero-budget redesign charter | Complete | `REDESIGN_CHARTER.md` |
| Initial redesign decision log | Complete | `DECISION_LOG.md` |
| GDD v0.1 | Draft committed | `GDD_ZERO_BUDGET_v0.1.md` |
| Requirements catalogue | Complete | `REQUIREMENTS_CATALOGUE.md` — 70+ traceable requirements |
| MVP scope and acceptance criteria | Complete (provisional baseline) | `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md` |
| Game rules specification | Complete (provisional ruleset) | `GAME_RULES_SPECIFICATION.md` |
| Tactical ability specification | Complete (provisional ruleset) | `TACTICAL_ABILITY_SPECIFICATION.md` |
| Technical architecture v0.1 | Not started | — |
| Contracts and schemas | Not started | — |
| Code / project / build | Not started by design | — |
| Automated tests | Not started | — |
| Playtest | Not started | — |

## 4. Work discipline

- Work in small, verifiable deliverables.
- After each deliverable, report what was created, what changed, what remains, and any unresolved risk.
- Use the labels **Approved**, **Provisional**, **Open**, **Implemented**, and **Verified** precisely.
- A document is not implementation. A committed file is not a passing test.
- Do not create a paid resource, enable billing, install software, publish a release, or change the old main branch without explicit owner authorization.
- The owner has delegated design and technical decisions, so do not interrupt progress for routine design approvals. Record major decisions and their consequences.
- Preserve the original GDD PDF and the legacy repository history.

## 5. Immediate next deliverable

**B01 — Repository and package structure**, isolating the new browser application without modifying legacy NEXUS roots.
