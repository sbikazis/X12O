# X12O — UI/UX Specification (MVP)

- **Document ID:** ZBR-A07
- **Revision:** 0.1
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Provisional interaction and layout specification; ready for visual direction and technical design, not implemented or usability-tested
- **Parent documents:** `GDD_ZERO_BUDGET_v0.1.md`, `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md`, `GAME_RULES_SPECIFICATION.md`, `TACTICAL_ABILITY_SPECIFICATION.md`, `AI_BEHAVIOR_SPECIFICATION.md`
- **Scope:** Offline 1 human vs 1 AI browser MVP; desktop-first responsive, touch-capable

> This document defines information architecture, interaction behavior, responsive rules, and feedback. Exact artwork, typography, final color tokens, and animation style belong to A08. No UI element may become an alternate authority for simulation rules.

## 1. UX goals and constraints

The interface must:
1. Make the four-region battlefield understandable at a glance.
2. Keep the primary strategic loop—territory, economy, squads, combat, abilities, Core—available without excessive navigation.
3. Explain why an action is legal, unavailable, rejected, or completed.
4. Preserve enough battlefield visibility while showing contextual controls.
5. Work with mouse, keyboard, and touch without requiring precision dragging.
6. Remain readable at 1280×720 desktop and 390×844 mobile viewports.
7. Use lightweight original 2D/2.5D Canvas presentation and ordinary browser UI; avoid expensive 3D, large textures, or paid UI dependencies.
8. Respect the A04/A05/A06 simulation authority, timing, costs, visibility, and command validation.

The UI is not a real-time strategy simulation. It sends commands and displays authoritative state/events. UI animation, visual interpolation, selection, and prediction never decide capture, damage, costs, or victory.

## 2. Information architecture and screen states

MVP contains four top-level screen states:

1. **Main Menu**
   - Game title and concise one-line premise.
   - Primary action: New Match.
   - Secondary actions: How to Play, Settings, Credits.
   - No account, login, shop, ads, inventory, or online matchmaking.
2. **Match Setup**
   - Brief objective and control reminder.
   - One available mode: Human vs AI.
   - Start Match and Back.
   - No map/difficulty selection in MVP because only one map and one baseline AI profile exist.
3. **Active Match**
   - Battlefield plus persistent status HUD.
   - Contextual selection/command panel.
   - Pause/settings overlay.
4. **Match Result**
   - Victory / Defeat / Draw.
   - Final cause (Core destroyed or timeout).
   - Final Core HP, owned regions, Control Score, and match duration.
   - Rematch and Main Menu.

The match screen must not require a separate screen for economy, squads, buildings, or abilities. Their essential controls remain available in the active match.

## 3. Desktop battlefield layout

### 3.1 Reference viewport and regions

At 1280×720, use a three-zone composition:

- **Top status bar:** approximately 64–76 px high.
- **Battlefield center:** flexible remaining height, never below 420 px at the reference viewport.
- **Bottom command dock:** approximately 150–190 px high, with contextual content.
- **Side information rail:** optional narrow panel around 240–280 px; collapse it before reducing battlefield below its minimum.

The initial desktop composition prioritizes battlefield readability. Panels must not obscure the region graph or hide a selected squad's location.

### 3.2 Top status bar

Persistent items, in order:
- Player side identity and Core HP/status.
- Provisions current amount and cap, plus concise production rate.
- Materials current amount and cap, plus concise production rate.
- Match timer.
- AI side identity and Core HP/status.
- Pause control.

Resource values update from authoritative state events. Production rates are estimates derived from currently functioning owned structures and Core income, consistent with A04. Use text/numbers and icons; never rely on color alone.

### 3.3 Battlefield map

The battlefield displays exactly four named regions and their connections:
- R0 — Player Home
- R1 — West March
- R2 — East March
- R3 — Rival Home

Connections are always visible as clear paths/edges. Layout may use a diamond or gently curved lane composition, but it must preserve the A04 graph:
- R0–R1, R0–R2, R1–R2, R1–R3, R2–R3.

Each region card/node displays:
- Region name and owner.
- Friendly/enemy squad presence that is currently visible.
- Owned structures and their status.
- Capture progress when capture is active or decaying.
- Contested state.
- Build-slot availability when the player owns the region.
- A concise visual indicator when a Core is present and its protection/vulnerability state is known.

Region identity must remain stable regardless of camera/layout. Region IDs are used internally; player-facing names may be localized later without changing IDs.

### 3.4 Map interactions

- Clicking/tapping a region selects it and opens its contextual details.
- Clicking/tapping an empty battlefield background clears region selection.
- Selecting a region never issues a movement or attack order by itself.
- A selected region is indicated by outline/shape/label as well as color.
- Hover may show a tooltip on desktop; touch uses an explicit info affordance.
- No free camera rotation or perspective switching exists in this 2D MVP. The entire four-region graph remains visible; optional pan/zoom is deferred unless usability testing proves it necessary.

## 4. Contextual command dock

The bottom dock changes according to the current selection while keeping its navigation categories stable:

1. **Overview**
2. **Squads**
3. **Build**
4. **Abilities**

The selected category and target are visibly indicated. The dock must not cover the only route between regions.

### 4.1 Overview

Shows:
- Selected region owner and contested state.
- Friendly and currently visible enemy forces.
- Capture progress and estimated remaining time when applicable.
- Structures and their construction/disabled/production state.
- Free build slots and legal placement options if owned.
- Current strategic warning (for example: home threatened, Core exposed, region contested).

### 4.2 Squads

Shows selected friendly squad cards with:
- Role, stable short identifier, current HP and health bar.
- Current region and movement/attack/hold/retreat order.
- Active status effects and relevant cooldown/attack state only when useful.
- A clear selection state.

Available commands:
- Move to a connected/reachable region.
- Attack a currently valid visible hostile squad, structure, or exposed Core according to A04.
- Hold/Defend.
- Retreat.

Command flow:
1. Select one or more friendly squads.
2. Choose an order.
3. Select a legal destination/target.
4. Show a preview of the intended command.
5. Confirm with one explicit command action (or select a destination after choosing Move).
6. Display accepted/rejected feedback and the resulting current order.

For Move, the UI may highlight the shortest legal route calculated under A04. It must not let the user choose a route that bypasses graph/path rules. Invalid destinations are disabled with a short reason.

Multi-select commands preserve A04's per-squad validation: valid squads receive the order; invalid squads remain unchanged. The UI reports how many succeeded and why others did not.

### 4.3 Build

Shows three structure options only:
- Provision Farm.
- Workshop.
- Outpost.

Each option shows:
- Resource cost (P/M).
- Build time.
- Main function.
- Availability state and exact reason when disabled.

After selecting a structure:
1. Highlight owned regions with legal free build slots.
2. Show unavailable regions with a concise reason (not owned, hostile presence, no free slot, structure cap, or insufficient resources).
3. User selects a legal region/slot.
4. Show a confirmation summary with cost and build time.
5. On confirmation, send the construction command.
6. Display authoritative construction progress and completion event.

Do not deduct resources optimistically before command acceptance. Rejected construction displays the stable reason and leaves resource displays unchanged.

### 4.4 Abilities

All four abilities are permanently visible in the dock:
- Rally
- Fortify
- Recon
- Disrupt

Each ability control shows:
- Name and short effect description.
- P/M cost.
- Cooldown countdown/progress.
- Affordable/unaffordable state.
- Target-selection state.
- Disabled reason where applicable.

Activation flow:
1. Select an ability.
2. Highlight only target types and regions that may satisfy its range/eligibility.
3. Select the target.
4. Show a concise effect/cost confirmation.
5. Confirm activation.
6. On authoritative acceptance, update resources/cooldown and show effect marker/duration.
7. On rejection, preserve resources/cooldown and show the A05 reason code in readable language.

Ability targeting must follow A05 exactly. The interface must not make hidden enemy targets selectable. Recon may target a legal region without revealing its hidden contents before activation.

## 5. Selection, focus and command model

- Only one primary selection context is active at a time: region, squad group, structure, or ability target.
- A selection is UI state only and is not part of authoritative match state.
- Escape clears target-selection mode or closes the topmost overlay; it does not cancel an already accepted simulation command.
- Right-click may be a desktop shortcut for contextual Move/Attack only when the target is unambiguous and legal; it must never bypass confirmation for cost-bearing actions.
- Left-click is the default selection action.
- Keyboard focus order follows visible reading order and never jumps unpredictably.
- The interface must distinguish **selected**, **hovered**, **target preview**, **command accepted**, and **command rejected** states.

## 6. Feedback and event presentation

Every action that changes or attempts to change game state must have visible feedback.

### 6.1 Command feedback

For accepted commands:
- Brief confirmation near the relevant panel/target.
- Updated authoritative resource/cooldown/order state.
- Optional event-log entry with action, target, and simulation time.

For rejected commands:
- Stable reason code translated into concise user-facing language.
- No false success animation.
- No resource/cooldown change.
- Preserve the previous valid squad order where A04 requires it.

Feedback should be specific:
- Not enough Provisions.
- Not enough Materials.
- Ability cooling down.
- Target not visible.
- Target out of range.
- Region not owned.
- No free build slot.
- Squad defeated or target no longer valid.
- Structure/squad cap reached.
- Match already ended.

### 6.2 Battle events

Provide a compact, dismissible event feed for strategically important events:
- Region captured/lost.
- Region contested.
- Squad recruited/defeated.
- Structure completed/destroyed/disabled/restored.
- Core exposed/protected/damaged/destroyed.
- Ability activated/expired/cancelled.
- Match timeout/result.

The feed is informational only. It must not be the sole source of critical status; current state remains visible in the battlefield/HUD.

### 6.3 Warnings

Use clear non-blocking warnings for:
- Home region threatened.
- Own Core exposed.
- A valuable region being captured.
- A structure disrupted.
- Resources insufficient for a selected action.
- Match entering endgame bands.

Warnings must not repeatedly flash or obscure command controls. Identical persistent warnings should be deduplicated until the underlying state changes.

## 7. Pause, settings and help

### 7.1 Pause

Pause overlay:
- Resume.
- Restart match (with explicit confirmation because it discards current match progress).
- How to Play.
- Settings.
- Main Menu (with confirmation).

When paused, simulation ticks stop. Match timer, construction, recruitment, capture, ability durations, and cooldowns all stop consistently with A04/A05. UI-only transitions may continue.

### 7.2 Settings

MVP settings:
- Master volume and separate music/effects volume only if audio is included.
- Motion/animation reduction toggle.
- UI scale or text-size control where practical.
- High-contrast mode.
- Control hints.

Settings are local preferences, not competitive advantages. No account or cloud sync is required.

### 7.3 How to Play

A concise in-game reference explains:
- Win by destroying the enemy Core or winning the timeout comparison.
- Capture forward regions to gain control score and strategic access.
- Farms produce Provisions; Workshops produce Materials and recruit squads; Outposts improve local vision/capture.
- Guard, Ranger, Raider roles and their basic differences.
- Four abilities, their costs, target rules, and cooldowns.
- How to select squads and issue Move/Attack/Hold/Retreat orders.
- Pause behavior and the 20-minute provisional time cap.

Do not force a long tutorial before the first match. The help reference is available from menu and pause.

## 8. Responsive behavior

### 8.1 Desktop (reference 1280×720)

- Persistent top status bar.
- Full four-region battlefield visible without scrolling.
- Bottom command dock.
- Side rail may show event feed and selected entity details.
- Mouse hover tooltips are supplementary, never essential.

### 8.2 Mobile (reference 390×844)

- Compact top bar: timer, both Core states, and resource values; secondary production rates move into an expandable status panel.
- Battlefield occupies the largest central area and all four regions remain reachable without horizontal page scrolling.
- Bottom dock becomes a tabbed, touch-friendly drawer.
- Minimum touch target: 44×44 CSS px where practical.
- Selection and command flow uses explicit tap steps; no hover-only behavior.
- Avoid drag-only squad commands. A tap-select → tap-order → tap-target flow is mandatory.
- Use a collapsible event feed and selected-region detail sheet.
- Keep the pause control reachable without covering a target region.

At 390×844, the layout may use vertical scrolling inside the command drawer, but the battlefield and essential status controls must remain accessible. Do not shrink labels until unreadable to fit every control at once.

### 8.3 Intermediate sizes and orientation

- Use responsive breakpoints based on available layout width, not device labels.
- At narrow widths, collapse side panels before reducing battlefield hit areas.
- Landscape mobile may use the desktop-like composition only when the usable height supports it; otherwise retain the mobile drawer.
- No UI state may depend on a fixed pixel coordinate.

## 9. Accessibility and readability

MVP accessibility requirements:
- Essential information is not encoded by color alone; combine color with labels, icons, shapes, patterns, or text.
- Text and controls maintain readable contrast against their backgrounds.
- Keyboard navigation reaches all essential actions and visible focus is clear.
- Buttons have meaningful accessible names; icon-only controls include text alternatives.
- Dynamic status updates are announced politely where screen-reader support is available; do not announce every tick or rapidly changing HP value.
- Reduced-motion setting suppresses nonessential movement, screen shake, and flashing.
- Avoid rapid flashing and avoid using animation as the only warning.
- Health, capture progress, cooldown, and construction progress include numeric or textual alternatives.
- Touch controls have sufficiently large hit areas and spacing.
- Important warnings use plain language and stable placement.

A formal accessibility certification is outside MVP scope, but these baseline practices are required.

## 10. Visual hierarchy and presentation rules

A08 defines final visual identity. A07 establishes these hierarchy rules:
1. Core danger and match outcome.
2. Battlefield ownership, contested regions, and squad presence.
3. Resource availability and active production.
4. Selected squad/structure and current order.
5. Tactical ability readiness and target context.
6. Secondary event history and help.

Use consistent visual encodings:
- Player and AI sides must remain distinguishable in grayscale or color-vision variation through shape/pattern/label differences.
- Neutral regions have a distinct neutral treatment.
- Contested state has a separate marker, not merely a blended owner color.
- Construction, disabled, disrupted, and destroyed states use distinct iconography/status labels.
- Friendly selection outlines must not be confused with attack/target previews.
- Avoid excessive particle effects, screen shake, gradients, or decorative clutter that hides strategic state.

All UI icons, fonts, illustrations, and sound assets must be original, open-license with recorded attribution, or created using tools that require no paid license. No asset may be copied from another game.

## 11. Performance and implementation constraints

- Browser UI should remain lightweight and usable on low-end hardware.
- Battlefield rendering uses Canvas 2D for map/units/effects; accessible HTML controls and text remain outside the canvas where practical.
- Avoid rendering every simulation tick as a full UI rerender. Update visible state from snapshots/events at a bounded presentation cadence.
- UI animation is presentation-only and may interpolate between authoritative simulation states.
- Pause and result overlays must not stop input handling or corrupt simulation state.
- If rendering slows, the simulation's deterministic tick contract remains authoritative; presentation may skip/interpolate frames without changing game outcomes.
- Avoid large image atlases, video backgrounds, 3D engines, paid analytics, remote fonts, and runtime dependencies that require paid services.
- All essential gameplay assets must be bundled/local after initial load so the offline match can continue without network access.

## 12. Error, loading and offline states

- Initial loading shows progress only when measurable; never fabricate a percentage.
- If essential assets fail to load, show a retry action and a readable error, not a broken blank battlefield.
- Once the game is loaded, starting and completing an offline match must not require a live network connection.
- If browser storage is unavailable, the game should still allow a match; optional preferences may fall back to defaults.
- If a command cannot be submitted due to an internal UI error, show a recoverable message and do not imply the simulation accepted it.
- Unexpected rendering errors must not silently change match state. Provide a safe return/restart path where possible.

## 13. Required usability and UI tests

Before A03 human playtest gate:
- Verify the complete match screen at 1280×720 and 390×844.
- Verify all four regions and all five graph connections are visible/understandable.
- Verify user can identify own/enemy Core status, resources, match timer, and region ownership.
- Verify selecting a region does not issue an unintended command.
- Verify squad selection and Move/Attack/Hold/Retreat command flow.
- Verify invalid commands display reasons and do not imply success.
- Verify construction flow shows legal locations, costs, and progress.
- Verify ability flow respects A05 targeting, range, visibility, cost, cooldown, and rejection behavior.
- Verify pause freezes all simulation-time systems and resume continues consistently.
- Verify result screen correctly explains Core victory or timeout scoring.
- Verify keyboard navigation and touch interactions for all essential actions.
- Verify no essential information relies on color, hover, animation, or sound alone.
- Verify the game remains usable when reduced motion is enabled and when optional audio is muted.

Usability acceptance remains governed by A03 Gate C: at least five external human playtesters, with at least four of five understanding the objective/movement and build/ability feedback. Document completion alone does not pass this gate.

## 14. Traceability and next step

- A03 MVP-010 requires a responsive, understandable interface for start, match, pause, and result states.
- A03 MVP-011 requires legible resources, regions, Core, squads, structures, abilities, and match status.
- A04 is authoritative for region graph, visibility, selection targets, command legality, and game-state changes.
- A05 is authoritative for ability activation, targeting, feedback reasons, and effect lifecycle.
- A06 is authoritative for AI decisions; the UI must not reveal hidden AI state or future decisions.
- **Next:** A08 — Visual Identity Brief, defining the original visual language, map/unit/structure treatment, asset plan, and $0 production constraints.

## 15. Open decisions for A08 / implementation

- Final color palette and side identity tokens.
- Typography and icon family.
- Exact region geometry and battlefield illustration treatment.
- Unit/structure icon and animation style.
- Sound inclusion and original/open-license asset selection.
- Exact breakpoint values after browser layout prototype.
- Whether optional pan/zoom is necessary after usability testing.

These decisions do not alter the four-region graph, gameplay rules, or MVP content boundary.
