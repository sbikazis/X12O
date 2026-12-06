# X12O — THE NEXUS
## Game Design Document (GDD)

- **Document version:** 0.1 — implementation baseline
- **Status:** Core concept approved; numeric balance remains subject to simulation
- **Repository:** `sbikazis/X12O`
- **Product:** Android-first Flutter game with authoritative online matches
- **Tagline:** *Every connection changes the universe.*

> This document replaces the legacy 12×12 XO / line-scoring design as the intended game direction. Legacy code and player data are not to be deleted until migration and compatibility have been assessed. This is the source of truth for the redesign; unresolved balance values are explicitly marked provisional rather than silently treated as proven.

---

# 1. Product vision

**X12O — THE NEXUS** is a premium, two-player, turn-based cosmic strategy game. Players build connected networks across a compact hexagonal battlefield, compete to control strategic Relays, disrupt the opponent's network, and combine six asymmetric cosmic forces with geometric formations.

The game must be:
- Easy to understand in the first match, difficult to master over time.
- Deterministic in ranked play: no dice, hidden critical-hit chances, or random combat outcomes.
- Deep without excessive rules overhead: every action has a clear cost, target, and result.
- Fair: cosmetic purchases never grant competitive advantages.
- Replayable through different force pairings, map decisions, timed formats, AI styles, puzzles, and seasonal competition.
- Visually premium, readable, responsive, and accessible.

**Core fantasy:** the network is the weapon; Relay control is the objective; disruption changes the battlefield.

## 1.1 Target experience

- Two players per match.
- Typical active match target: approximately 8–15 minutes; this is a product target, not a guaranteed duration.
- A match is composed of turns, actions, and (in timed formats) rounds.
- Each player chooses two of six forces before a match.
- The server is authoritative for all online game state, clocks, legal actions, results, and rating updates.

# 2. Visual identity and world

## 2.1 Art direction

Premium cosmic science-fantasy, not childish and not visually noisy.

- Background: deep-space black/navy with restrained nebula depth.
- Primary energy: plasma cyan.
- Secondary energy: nebula violet.
- Strategic emphasis: stellar gold.
- Danger/disruption: controlled crimson.
- Text: high-contrast silver/white with muted secondary text.
- Surfaces: layered dark panels, subtle glass/metal materials, precise borders.
- Motion: purposeful energy flows, node pulses, relay capture effects, clear combat feedback.
- Sound: restrained cosmic ambience, distinct action cues, optional music and haptics.

The board must remain the clearest element during play. Effects must never obscure legal cells, ownership, shields, connectivity, or timers. Colour must not be the only way to distinguish players; use shapes, outlines, labels, and patterns too.

## 2.2 Six cosmic forces

These are gameplay identities and lore families, not merely colour themes.

| Force | Identity | Gameplay role |
|---|---|---|
| VOID | Displacement / spatial distortion | Move and reposition enemy nodes |
| TIDE | Reconnection / flow | Restore broken network links |
| NOVA | Overcharge / plasma | Defensive counter-energy |
| LIFE | Restoration / renewal | Recover a recently destroyed node |
| CHAOS | Disruption / instability | Suppress strategic Relay scoring |
| CHRONOS | Temporal echo | Reverse a recent friendly movement |

# 3. Hex battlefield

## 3.1 Board geometry

- Radius-3 hexagon.
- 37 total cells.
- Axial coordinates `(q,r)`.
- A coordinate is legal iff `abs(q) <= 3`, `abs(r) <= 3`, and `abs(q+r) <= 3`.
- Six neighbour directions: `(1,0)`, `(1,-1)`, `(0,-1)`, `(-1,0)`, `(-1,1)`, `(0,1)`.
- Adjacency is always computed from these coordinates, never from screen pixels.

## 3.2 Cell terrain

Terrain is a property of a cell; a Relay may be occupied by a player's node.

- 28 NORMAL cells.
- 7 RELAY cells: centre `(0,0)`, plus `(2,0)`, `(0,2)`, `(-2,2)`, `(-2,0)`, `(0,-2)`, `(2,-2)`.
- 2 ANCHOR cells: Player A at `(3,0)`; Player B at `(-3,0)`.
- Anchors are immutable roots, cannot move, cannot be captured, and cannot be attacked.
- Each cell can contain at most one occupying object. A Relay is terrain, not a separate occupying object.

## 3.3 Starting position

Player A:
- Anchor at `(3,0)`.
- Starting CORE NODEs at `(3,-1)` and `(2,-1)`.

Player B:
- Anchor at `(-3,0)`.
- Starting CORE NODEs at `(-3,1)` and `(-2,1)`.

Both players start with 3 Energy. Player A starts the first turn. In repeated head-to-head matches, first-turn priority alternates. The initial force pair is selected before the match begins.

# 4. Pieces, connectivity, and ownership

## 4.1 CORE NODE

- Occupies one cell.
- Has one hit point.
- May carry zero or one Shield token.
- Has a stable node ID for replay, restoration, and previous-position tracking.
- Cannot share a cell with another node or an Anchor.

## 4.2 Connectivity

A player's node is **connected** if a path of adjacent friendly nodes reaches that player's Anchor. Connectivity is recomputed after every topology-changing action.

Connected nodes may:
- Contribute to Relay control.
- Be used for actions that explicitly require a connected node.
- Participate in connected Constellation formations.
- Act as the source of a legal deployment.

Disconnected nodes:
- Remain on the board.
- Cannot score Relay control.
- Cannot attack, move, or participate in formations requiring connectivity.
- May be reconnected by building a physical path or using TIDE.

A temporary TIDE link is represented as a temporary graph edge, not as a physical board cell. Connectivity is recalculated using the normal adjacency graph plus that temporary edge.

# 5. Turn economy and basic actions

## 5.1 Action Points (AP)

At the start of a match, each player receives **1 AP on their first turn**, so both sides get one opening action before regular turns begin. After completing that first turn, each player receives **2 AP at the start of every subsequent turn**. AP do not carry over. Each listed action costs 1 AP. A player may end a turn early; unused AP are lost. A turn ends when the player has spent their available AP or chooses End Turn.

## 5.2 Energy

- Starting Energy: 3.
- Maximum Energy: 6.
- At the start of each turn after the player's first turn, that player gains +2 Energy, capped at 6.
- Energy is never negative.
- An action is validated completely before AP or Energy is deducted.
- If validation fails, no resource is spent.
- Energy does not regenerate during round breaks.

## 5.3 Basic action reference

| Action | AP | Energy | Rules |
|---|---:|---:|---|
| DEPLOY | 1 | 1 | Place a new node on an empty cell adjacent to a connected friendly node or own Anchor |
| MOVE | 1 | 1 | Move one connected friendly node to an adjacent empty cell |
| STRIKE | 1 | 2 | Attack an adjacent enemy node using a connected friendly node |
| FORTIFY | 1 | 1 | Give a friendly node without a Shield one Shield |
| WAIT | 1 | 0 | Spend one AP without changing the board |

A player can use two basic actions in one turn, subject to Energy and legality. Example: DEPLOY + FORTIFY, MOVE + STRIKE, or two DEPLOY actions.

## 5.4 Movement and deployment

- Only an empty legal cell can receive a deployed or moved node.
- MOVE requires the moving node to be connected before the action.
- The destination must be one of the six adjacent cells.
- Moving a node can disconnect other nodes; this is allowed and immediately recalculated.
- DEPLOY must be adjacent to a connected friendly node or the player's Anchor.
- A deployment onto a Relay can establish control only if the new node is connected.
- No action may place a node outside the 37-cell board.

## 5.5 Combat and Shield

STRIKE requires a connected friendly attacker and an adjacent enemy node.

- If the target has a Shield, the Shield is consumed and the node survives.
- Otherwise the target node is removed.
- The attack has no random hit chance or critical-hit multiplier.
- After removal, connectivity is recalculated immediately.
- ANCHOR cannot be targeted.

FORTIFY creates one Shield token. A Shield absorbs one STRIKE or one VOID displacement attempt, then is removed. Shields do not stack.

# 6. Cosmic forces

Each player selects **two distinct forces** before a match. The chosen pair is locked for the match. Each selected force ability can be used once per round, costs 1 AP, and has the Energy cost below. In Endless Convergence, each selected ability can be used once per 10 completed turns by its owner; this cooldown rule is a provisional substitute for round resets and must be validated in simulation.

| Force | Ability | AP | Energy | Effect |
|---|---|---:|---:|---|
| VOID | DISPLACEMENT | 1 | 3 | Move an adjacent enemy node to a different empty cell adjacent to its current cell. Shield cancels the displacement and is consumed. |
| TIDE | RECONNECTION | 1 | 3 | Create a temporary link between one disconnected friendly node and one connected friendly node or the friendly Anchor. The linked component counts as connected until the start of the caster's next turn. |
| NOVA | OVERCHARGE | 1 | 2 | Give one connected friendly node an Overcharge Shield. It absorbs one STRIKE or VOID effect; the attacker also loses 1 Energy when the shield is consumed. No shield stacking. |
| LIFE | RESTORATION | 1 | 3 | Restore one friendly node destroyed during the immediately preceding opponent turn. Prefer its former cell if empty; otherwise choose an empty adjacent legal cell. The restored node has no Shield. |
| CHAOS | DISRUPTION | 1 | 3 | Suppress one opponent-controlled Relay until the end of the current round. It remains occupied but provides no control credit and cannot satisfy a dominance condition while suppressed. |
| CHRONOS | ECHO | 1 | 3 | Return one friendly node moved by its owner during that owner's immediately preceding turn to its recorded previous cell, if that cell is empty. Does not reverse attacks, destruction, energy, score, or opponent actions. |

## 6.1 Ability resolution rules

- Ability targets and all preconditions are validated atomically before costs are charged.
- A failed ability does not consume AP, Energy, or its once-per-round use.
- An ability cannot move, damage, or remove an Anchor.
- An ability cannot create a node or duplicate a node ID.
- Temporary effects have explicit server timestamps/turn boundaries and are included in replay events.
- TIDE creates a graph edge; it does not teleport a node.
- TIDE's temporary link ends at the start of its owner's next turn, before that turn's actions.
- CHAOS suppression ends at the round boundary. If it is used in the final round, it ends when the match ends.
- LIFE can restore only a node destroyed in the immediately preceding opponent turn; it cannot restore a node removed by an older event.
- CHRONOS only reverses the owner's own immediately preceding MOVE, not VOID displacement.
- Ability cooldowns reset at each timed round boundary. The Endless cooldown is provisional and must be simulation-tested.

# 7. Constellation formations

Formations are geometric, deterministic bonuses. A formation reward can trigger at most once per formation type per player per round. Rebuilding the same formation after it breaks does not award a second reward that round.

| Formation | Exact condition | Reward |
|---|---|---|
| TRIAD | Three connected friendly nodes occupy three pairwise-adjacent cells forming one elementary triangle on the hex grid | +1 Energy, capped at 6 |
| BRIDGE | A continuous connected chain of at least four friendly nodes includes nodes occupying two distinct Relay cells | The player's next MOVE costs 0 Energy (still costs 1 AP) |
| CROWN | Three connected friendly nodes occupy three alternating neighbour cells around the same Relay (neighbour direction indices separated by two steps around the six-direction ring) | That Relay ignores the first CHAOS attempt against it this round |

Formation detection occurs after each action and connectivity recalculation. A formation is recorded in the event log with its exact participating node IDs and cells. The CROWN protection is consumed only when it blocks a valid CHAOS action. ECLIPSE is not part of the initial competitive release; it may be considered as a future expansion after balance testing.

# 8. Relay control and victory

## 8.1 Relay control

A Relay is controlled by a player only while it contains that player's connected node and is not suppressed by CHAOS. An empty Relay or one occupied by a disconnected node is uncontrolled.

Relay control is recorded continuously by the server as time intervals. There are no separate per-turn Influence points in the implementation baseline; this avoids conflicting point thresholds between one-round and three-round formats.

**Central Relay response window:** central-control judge time starts only after the controlling player retains the connected, unsuppressed centre through the opponent's next complete turn. A loss of control, disconnection, or suppression cancels the pending claim; a later recapture starts a new response window. Outer Relay time continues to accrue normally. This prevents first-action initiative from creating immediate central-score credit before the opponent can respond.

## 8.2 Immediate victory conditions

**NEXUS DOMINANCE**
- The player controls the central Relay and at least four of the six outer Relays (five Relays total).
- The condition must remain true through the end of the opponent's next complete turn.
- If the player loses any required Relay or it becomes suppressed before confirmation, the dominance attempt is cancelled.
- The check is performed after all actions and end-of-turn effects resolve.

**CORE COLLAPSE**
- At the start of a player's turn, they have no connected CORE NODEs.
- The server enumerates every legal recovery action available to that player, including DEPLOY adjacent to their Anchor, available TIDE, and eligible LIFE restoration.
- If no legal action can establish or restore a connected node, the opponent wins.
- Merely having a disconnected node is not an automatic loss if a legal reconnection action exists.

**SURRENDER**
- A player may surrender from the match menu. Confirmation is required. The opponent wins immediately.

**FORFEIT**
- Triggered by the defined repeated time violations or an expired disconnect-recovery grace period, according to the match format's rules.

**TIME VICTORY**
- If the final timed round expires without another victory condition, the match is decided by the judge scorecards.

# 9. Match formats, clocks, and rounds

| Format | Active time | Break |
|---|---|---|
| QUICK RIFT | 1 × 5 minutes | None |
| STANDARD NEXUS | 3 × 3 minutes | 30 seconds between rounds |
| CHAMPION'S RIFT | 3 × 5 minutes | 45 seconds between rounds |
| ENDLESS CONVERGENCE | No round timer | No round breaks |

## 9.1 Timed-round rules

- The round clock is authoritative and runs on the server.
- Each player also has a personal thinking-time bank for the round: 180 seconds in a 5-minute round and 110 seconds in a 3-minute round. The personal clock runs only while that player owns the turn; the global round clock runs continuously. The combined banks intentionally exceed the global round duration (60 seconds of total buffer in 5-minute rounds; 40 seconds in 3-minute rounds), so a player is not forced to forfeit merely because both clocks together equal the round timer and turn alternation creates a one-turn imbalance.
- The action clock is capped at 25 seconds per action, even if the player's bank has more time remaining.
- If the 25-second action clock expires, the action is treated as a timeout/pass, one AP is consumed, and a time violation is recorded.
- If a player's personal bank reaches zero before the round buzzer, that player forfeits immediately.
- Three action-time violations by the same player in a match also cause a forfeit.
- At the round buzzer, no new action may begin. Only actions fully validated and committed by the server before the buzzer count.
- The board and surviving pieces persist between rounds; the match is not reset.
- At a round boundary, temporary round effects expire, per-round ability uses and formation rewards reset, and the starting player alternates.
- Energy is carried forward; no Energy is granted during the break.
- The server finalizes that round's judge card from the event/time ledger.
- At the beginning of each new round, both personal thinking-time banks reset to the amount defined for that round format.
- During the break, players can inspect the scorecard and replay highlights, but cannot change forces or alter the board.

## 9.2 Endless rules

Endless has no round timer or round breaks, but each player receives a 5-minute personal thinking-time bank for the whole match. The 25-second action deadline and three-strike time-forfeit rule remain active. A player whose bank reaches zero forfeits. Ability cooldowns use the provisional 10-owner-turn rule described above. Endless is initially a casual mode, not ranked, until long-match balance and abuse testing are complete.

## 9.3 Disconnect handling

- Disconnect does not pause the server clock.
- The player may reconnect using the same authenticated seat/session.
- A short reconnect grace period is configurable by mode; initial target is 45 seconds.
- If the grace period expires while the player's turn is active, the match is forfeited.
- A server outage is not treated as a player forfeit. The match is recovered from the last committed authoritative state or voided under a consistent outage policy.

# 10. Judge scorecards

Each timed round awards exactly 100 judge points split between both players.

| Category | Weight | Raw measurement |
|---|---:|---|
| Outer Relay Control | 40 | Outer Relay ownership-seconds, across the six outer Relays |
| Network Integrity | 20 | Time-weighted proportion of the player's deployed nodes that are connected |
| Central Dominance | 15 | Centre Relay ownership-seconds |
| Tactical Impact | 15 | Capped, logged successful tactical impact units |
| Constellation Mastery | 10 | Unique formation completions, capped per round |

For each category, the two players' raw values are converted to a proportional share of that category's weight. If both raw values are zero, the category is split evenly. The sum of both players' points for a round is exactly 100.

Tactical impact units are event-based and non-repeatable: enemy node destroyed = 2; enemy node disconnected by a topology-changing action = 1 per newly disconnected node per event; enemy Shield consumed = 0.5. Duplicate event IDs are ignored. The total per-player tactical raw value is capped at 10 per round. These weights and the cap are provisional and must be calibrated by simulation.

Constellation raw value is the count of unique completed formation types (maximum three in the initial rule set); no repeated reward farming.

For multi-round formats, round cards are added. If total points tie, tie-breakers are applied in this order:
1. Total outer Relay control-seconds.
2. Total central Relay control-seconds.
3. Network-integrity raw value.
4. Tactical-impact raw value.
5. If still tied, a short Sudden Convergence tiebreaker begins: 60 seconds, same board, alternating first action, judge card based only on outer and central Relay control; if still exactly tied, the result is a draw in casual modes and a shared placement in the leaderboard. Ranked rules may require a decisive tiebreaker after simulation.

All judge inputs and category calculations must be visible in match details and reproducible from the event log. No opaque human or random judge decision is allowed.

# 11. Game modes and AI

## 11.1 Modes

- **NEXUS TRIALS:** guided lessons and authored tactical puzzles.
- **AI ARENA:** offline matches against four AI levels.
- **QUICK RIFT:** 1 × 5-minute casual timed match.
- **STANDARD NEXUS:** 3 × 3-minute match.
- **CHAMPION'S RIFT:** 3 × 5-minute match.
- **ENDLESS CONVERGENCE:** untimed casual match.
- **PRIVATE RIFTS:** invite-code or friend-invite matches.
- **RANKED NEXUS:** rating-based competitive queue, enabled only after server rules and balance pass release gates.
- **DAILY ANOMALY:** deterministic shared puzzle/challenge; does not affect ranked rating.

## 11.2 AI levels

- INITIATE: learns legal actions, basic deployment, and Relay capture.
- STRATEGIST: maintains connectivity, protects exposed nodes, and values energy.
- COMMANDER: plans tactical exchanges, force usage, and opponent responses.
- NEXUS: deeper lookahead, opponent-threat analysis, strategic adaptation, and endgame evaluation.

AI must use the same legal-action generator and rules as human players. It receives no hidden information and cannot cheat with extra Energy, time, or actions. Distinct AI personas may prioritize CONQUEROR (expansion), WARDEN (defense), DISRUPTOR (network cuts), and ARCHITECT (formations); persona changes evaluation weights, not rules.

# 12. Player identity, accounts, and profile

## 12.1 Authentication

Target account methods:
- Email registration and login.
- Email verification.
- Password reset through expiring, single-use links.
- Google Sign-In.
- Guest play with later account linking that preserves progress.

Security requirements:
- Passwords stored only as strong salted password hashes using a password-hashing algorithm.
- Short-lived access tokens and revocable/rotatable sessions.
- Rate limits and abuse protection on authentication endpoints.
- Never expose password material or raw credential tokens in logs.
- Linking providers must prevent duplicate or silently merged accounts.
- Account deletion and data export/privacy flows must be supported according to applicable requirements.

The current repository's player-token identity is not equivalent to complete email/Google authentication. Do not claim those providers are live until implemented and tested.

## 12.2 Onboarding

1. Choose language.
2. Register, sign in, or continue as guest.
3. Verify email when email registration is used.
4. Choose a unique display name.
5. Choose country from a searchable complete country list with flag.
6. Choose a built-in avatar or upload an image.
7. Crop, zoom, position, preview, and confirm the avatar.
8. Review and save the profile.
9. Start the short interactive tutorial.

Language can be changed during onboarding and in settings. Profile creation must not be blocked by optional cosmetic choices.

## 12.3 Profile

Display name, avatar, country/flag, join date, level/XP, current and peak rating, match count, wins/losses/draws, win rate, recent matches, achievements, favourite force pairings, Relay-control statistics, tactical statistics, and season badges.

Users can control privacy and who can send friend requests or invites.

# 13. Application information architecture

Primary destinations:
- HOME
- PLAY
- RANKED
- SOCIAL
- PROFILE
- TRAINING
- ACHIEVEMENTS
- MATCH HISTORY / REPLAY
- SETTINGS

## 13.1 Home

Priorities: clear player identity, one prominent PLAY action, rating/season snapshot, pending friend invites, daily challenge, and recent match. Avoid dense card grids and tiny text.

## 13.2 Play

Show each mode with duration, rules summary, whether it is ranked, and force selection. Matchmaking must show searching, opponent found, cancellation, connection, and failure states.

## 13.3 Social

Player search, friend requests, accepted friends, presence, direct invites, private rooms, invite codes/links, block, and report.

## 13.4 Match history and replay

Store a versioned ordered event log, not screen video. Replay must reconstruct board state, ownership, connectivity, abilities, clocks, Relay-control intervals, round cards, and final result. Users can pause, step, scrub, and inspect a move's explanation.

## 13.5 Settings

Language, sound/music, haptics, motion intensity, accessibility, notifications, privacy, account/security, data export/deletion, and sign out. Every visible control must work; incomplete features must be hidden or clearly marked unavailable, never presented as functioning.

# 14. Localization and accessibility

Initial language targets: Arabic, English, French, Spanish, Portuguese, Japanese.

- Arabic uses true RTL layout, appropriate typography, mirrored navigation where appropriate, and correct number/date formatting.
- The hex-board coordinate system and gameplay geometry never mirror in a way that changes game rules.
- Text scaling and contrast must be supported.
- Player identity must not rely on colour alone.
- Reduced motion, sound and haptic controls are required.
- Screen-reader labels are required for important controls and status indicators.
- Layouts must work on compact Android phones and larger screens.

# 15. Ranking, seasons, rewards, and retention

## 15.1 Ranked rating

Use an Elo/Glicko-family rating model, selected after simulation and calibration. Rating changes depend on opponent rating, expected result, and actual match result—not on cosmetic inventory, number of moves, or judge-category farming.

New players have provisional ratings. Casual, AI, puzzle, and private friend matches do not affect ranked rating. Disconnect and collusion abuse must be detected. Provide transparent match-result and rating-change explanations.

## 15.2 Seasons

Initial target: 8-week seasons. Each season has a theme, leaderboard, weekly challenges, cosmetic rewards, and end-of-season badges. Preserve lifetime history and peak rating. Seasonal rating reset/soft reset values are provisional and must be published before each season.

## 15.3 Currency and cosmetics

NEXUS CREDITS may be earned from matches, challenges, achievements, and seasonal milestones. They may unlock node skins, board appearances, attack effects, victory animations, profile frames, and titles.

No paid or earned item may grant AP, Energy, extra abilities, improved hit chances, rating, or any competitive gameplay advantage. Avoid pay-to-win mechanics.

## 15.4 Challenges

Daily Anomaly uses the same deterministic puzzle and rules for all players on a given day. Players may retry for learning; best result is recorded. Weekly challenges may combine objectives across several matches. These do not affect ranked rating.

# 16. Technical architecture

The existing stack is retained where appropriate:

- Flutter/Dart Android application.
- Cloudflare Worker for API and orchestration.
- Cloudflare D1 for persistent player, match, rating, friend, achievement, and season records.
- Cloudflare Durable Objects for authoritative live match rooms and matchmaking coordination.
- Pure Dart rules package for deterministic local simulation, AI, and replay validation.
- A corresponding server-side JavaScript rules implementation, or a shared generated rules specification, for authoritative online validation.
- Versioned match event log for replay and audit.

## 16.1 Server-authoritative action flow

1. Authenticate the player and verify their seat.
2. Load the current authoritative match revision.
3. Verify match status, active player, clock, action deadline, AP, Energy, target, force cooldown, and all rule preconditions.
4. Apply the action atomically.
5. Recompute connectivity, Relay control, formations, timers, and victory conditions.
6. Append a unique ordered event and persist the new revision.
7. Broadcast the authoritative update to both players.

Clients never submit scores, winners, clocks, board snapshots, or authoritative turn changes. Commands include match ID, authenticated seat, expected revision/sequence, unique request ID, action type, and target data. Duplicate request IDs must be idempotent.

## 16.2 Existing infrastructure preservation

The current repository already has a Flutter app, legacy Classic/Arena game engines, tests, a Worker, D1 schema, and Durable Object classes. The current Worker configuration includes existing `MATCH_ROOMS` and `MATCHMAKING` Durable Object bindings and SQLite migrations.

**Preservation rules:**
- Do not recreate, rename, or delete existing Durable Object namespaces.
- Do not reset or replace the production D1 database.
- Do not edit existing migration history; add forward-only migrations.
- Do not delete legacy game files until the new engine is integrated and old data compatibility is decided.
- Preserve player IDs, friendships, achievements, ratings, and match history wherever possible.
- Use a versioned match ruleset identifier so old replays remain interpretable.
- Do not deploy a schema or Worker change to production until local tests and a safe migration plan pass.

## 16.3 Logical data domains

Users and credentials; player profiles; player stats; matches; match participants; match rounds; ordered match events; rating history; seasons; friendships and requests; blocks/reports; achievements; challenges; reward balances; cosmetic inventory.

These are logical domains, not instructions to create all tables at once. Schema changes must be incremental and backward-compatible.

# 17. Quality, testing, and release gates

## 17.1 Rules tests

- Exactly 37 legal board cells and six neighbours per interior cell.
- Correct Relay and Anchor coordinates.
- Starting positions and connectivity.
- Every legal and illegal DEPLOY/MOVE/STRIKE/FORTIFY/WAIT action.
- Shield and Overcharge interactions.
- Every force ability, invalid target, cooldown, and expiration.
- Connectivity after every topology change.
- All Constellation geometries and once-per-round rewards.
- NEXUS DOMINANCE and CORE COLLAPSE edge cases.
- Round clocks, action deadlines, time violations, disconnect/reconnect.
- Judge scorecards and deterministic tie-breakers.
- Replay equivalence: replaying committed events yields exactly the stored final state.

## 17.2 Balance simulation

Simulate every force pair, both starting positions, diverse strategic policies, and timed formats. Measure win rates, first-player advantage, average match duration, force pick rates, ability usage, early-win frequency, judge-decision frequency, draws, and dominant strategies.

Starting Energy, regeneration, action costs, ability cooldowns, action deadline, tactical-impact weights, and the judge formula are **provisional balance parameters**. Change them only through documented, tested ruleset versions.

## 17.3 Product and platform tests

Authentication, account linking, avatar upload/cropping, country search, localization/RTL, social flows, private invites, matchmaking, reconnects, accessibility, compact-screen layout, memory, battery, and Android performance.

## 17.4 Release gate

No public ranked release until:
- No critical/high-severity rules or security defects remain.
- Client and server rule implementations agree on test vectors.
- Server rejects illegal, stale, duplicated, or out-of-turn commands.
- Match replay reproduces authoritative outcomes.
- Database migration and rollback/recovery plans are verified.
- AI and balance simulations show no unacceptable dominant strategy.
- All primary UI controls work and all supported languages pass layout checks.
- Real-device Android testing passes.

# 18. Development roadmap

**Phase I — Core rules foundation**
- Add a new isolated Nexus domain model and 37-cell hex geometry.
- Implement deterministic state, legal-action generation, turn economy, connectivity, and core actions.
- Add comprehensive unit/property tests.
- Keep legacy engine intact during the transition.

**Phase II — Forces and tactical systems**
- Implement six forces, temporary effects, Constellations, victory conditions, judge calculations, and deterministic simulation.
- Validate all interactions and edge cases.

**Phase III — Board and match UX**
- Build the premium hex board, node/Relay/Anchor presentation, action controls, turn feedback, clocks, and match result screen.
- Add interactive tutorial and AI Arena.

**Phase IV — Online authoritative matches**
- Extend existing Worker/DO infrastructure safely.
- Implement Nexus protocol, authoritative rules, event persistence, reconnects, clocks, and replay.
- Preserve existing namespace IDs and D1 data.

**Phase V — Player identity and social**
- Email/Google authentication, guest linking, profile, avatars, country selector, friends, private rooms, localization polish.

**Phase VI — Competitive ecosystem**
- Ranked rating, seasons, leaderboards, achievements, daily challenges, cosmetics, replay analysis.

**Phase VII — Release**
- Security review, balance simulation, automated tests, Android device QA, store preparation, production rollout.

# 19. Implementation decision log

The following are fixed product decisions:
- The game is a complete redesign; legacy XO and 12×12 line scoring are not the target gameplay.
- Board: radius-3 hexagon, 37 cells, seven Relays, two Anchors.
- Cosmic dark premium visual direction.
- Two selected forces per player from six.
- Two AP per turn; Energy resource with cap 6.
- Four timed/casual formats as specified.
- Judge scorecards for timed-round decisions.
- No pay-to-win.
- Server-authoritative online rules.
- Existing backend infrastructure and player data are preserved where practical.

The following are provisional and must be calibrated before ranked launch:
- Energy costs and regeneration.
- Exact ability balance and cooldown parameters.
- 25-second action deadline and three-strike forfeit.
- 45-second reconnect grace.
- Judge tactical-impact weights and caps.
- Rating algorithm and season reset.
- Sudden Convergence tiebreaker duration and ranked draw policy.
- Endless force cooldown.

**Implementation priority:** build and test the new pure game engine first. Do not redesign account systems or production database before the core rules are executable and verified.
