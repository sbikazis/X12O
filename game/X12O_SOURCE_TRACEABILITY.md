# X12O — THE NEXUS Source-to-Spec Traceability

**Audit date:** 2026-12-03  
**Branch audited:** `main`  
**Scope:** Flutter/Dart client, NEXUS rules engine, Cloudflare Worker/Durable Objects, D1 migrations, automated tests, localization and primary screen routing.

This document maps product requirements to concrete source and test evidence. It is a static repository traceability pass, not a live production audit or physical-device QA. A file existing is evidence of an implementation path, not proof that every acceptance criterion is satisfied.

## 1. Traceability legend

- **Covered:** a clear implementation path and directly relevant automated test(s) were located.
- **Partial:** code exists, but coverage or user-facing behavior does not meet the full requirement.
- **Missing:** no NEXUS-complete source implementation was located in the audited source tree.
- **External gate:** source and automated checks exist, but real-device, live-service, security or operational evidence is still required.

## 2. Requirements-to-source matrix

| Requirement ID | Specification requirement | Primary implementation | Automated evidence | Status / gap |
|---|---|---|---|---|
| CORE-01 | Radius-3 axial hex, 37 cells, six directions, Relay and Anchor positions | `lib/game/nexus/nexus_types.dart`; `lib/game/nexus/nexus_engine.dart`; `worker/src/nexus_rules.js` | `test/nexus_engine_test.dart`; `test/nexus_parity_vectors_test.dart`; `worker/test/nexus_rules.test.mjs`; `test/fixtures/nexus_parity_vectors.json` | **Covered baseline.** Add generated geometry/property coverage for all coordinates, rotations, occupancy and edge cases |
| CORE-02 | Node ownership, connectivity, deploy/move/strike/fortify/wait, AP and Energy | `lib/game/nexus/nexus_state.dart`; `lib/game/nexus/nexus_engine.dart`; `worker/src/nexus_rules.js` | `test/nexus_engine_test.dart`; `test/nexus_parity_vectors_test.dart`; Worker NEXUS rules tests | **Covered baseline.** Expand malformed/invalid command parity and invariant/property tests |
| FORCE-01 | VOID, TIDE, NOVA, LIFE, CHAOS and CHRONOS | `lib/game/nexus/nexus_abilities.dart`; `worker/src/nexus_rules.js` | `test/nexus_abilities_test.dart`; `test/nexus_parity_vectors_test.dart`; `worker/test/nexus_rules.test.mjs` | **Covered baseline.** Full interaction matrix remains, especially effect expiry, shield interactions, fallback cells and ward consumption |
| FORM-01 | TRIAD, BRIDGE and CROWN geometry and once-per-round rewards | `lib/game/nexus/nexus_objectives.dart`; `lib/game/nexus/nexus_engine.dart`; `worker/src/nexus_rules.js` | `test/nexus_objectives_test.dart`; `test/nexus_engine_test.dart`; shared parity fixture and Worker NEXUS rules tests | **Covered baseline.** Add rotation/reflection/property and simultaneous-trigger coverage |
| VICT-01 | NEXUS Dominance, Core Collapse, surrender, time/disconnect forfeits | `lib/game/nexus/nexus_adjudicator.dart`; `lib/game/nexus/nexus_engine.dart`; `worker/src/nexus_rules.js` | `test/nexus_adjudicator_test.dart`; `worker/test/nexus_rules.test.mjs` | **Covered baseline.** Continue generated edge-case and replay/result equivalence tests |
| CLOCK-01 | Four formats, round clocks, banks, action deadline, breaks, scorecard and tie-break | `lib/game/nexus/nexus_clock.dart`; `worker/src/nexus_clock.js`; `worker/src/nexus_room.js` | `test/nexus_clock_test.dart`; `test/nexus_scorecard_parity_test.dart`; `worker/test/nexus_clock.test.mjs`; `test/fixtures/nexus_scorecard_vectors.json`; `test/fixtures/nexus_match_tiebreak_vectors.json` | **Covered in deterministic tests.** Physical-device buzzer/race and background/resume remain external gates |
| AI-01 | Four AI levels and five evaluation personas; legal deterministic decisions | `lib/game/nexus/nexus_ai.dart`; local match integration in `lib/screens/nexus_match_screen.dart` | `test/nexus_ai_test.dart`; `test/nexus_ai_symmetry_test.dart`; `test/nexus_balance_simulation_test.dart` | **Measured imbalance; not balance-approved.** CI run `47189348481` completed the aligned 4,500-match, 32-decision proxy: first seat won 250/450 force-sweep games and 500/900 overall persona games (55.6%). CONQUEROR won 744/900 (82.7%); DISRUPTOR 354/900 (39.3%); ARCHITECT 410/900 (45.6%); WARDEN 486/900 (54.0%). These are offline turn-step results, not timed-match proof. |
| TRIAL-01 | Eleven authored Trials with legal engine-backed objectives, hints, retry and progression | `lib/game/nexus/nexus_trials.dart`; `lib/screens/nexus_trials_screen.dart`; `lib/game/nexus/nexus_abilities.dart` | `test/nexus_trials_test.dart`; `test/nexus_abilities_test.dart`; `test/nexus_navigation_test.dart` (new, CI pending) | **Covered campaign baseline; screen acceptance being expanded.** Adaptive missions, more combined-force puzzles and NEXUS Daily Anomaly remain |
| UI-01 | Home destinations, match setup branches, force selection, tutorial, local match controls, Trials and online lobby form | `lib/screens/home_screen.dart`; `lib/screens/match_setup_screen.dart`; `lib/screens/nexus_force_selection_screen.dart`; `lib/screens/nexus_match_screen.dart`; `lib/screens/nexus_tutorial_screen.dart`; `lib/screens/nexus_online_lobby_screen.dart`; `lib/widgets/nexus_board_widget.dart` | `test/nexus_navigation_test.dart`; `test/nexus_journey_interaction_test.dart`; `test/nexus_board_accessibility_test.dart` (latest CI pending) | **Partial.** Tests cover Home destinations, Classic/Dominion/NEXUS setup branches, both-player force selection, all seven tutorial steps, local match action/toolbar controls, Trials hint, online lobby form validation and all accessibility switches. Profile edit/save and Friends search/refresh smoke paths are covered by `test/profile_journey_interaction_test.dart`; friend request/accept/challenge/remove, replay, live online match/reconnect/results, Classic/Arena controls, full screen-reader journey and device layout remain open |
| ONLINE-01 | Private NEXUS room create/join, authenticated seat, server-authoritative WebSocket actions and state | `lib/online/nexus_online_client.dart`; `lib/screens/nexus_online_lobby_screen.dart`; `lib/screens/nexus_online_match_screen.dart`; `worker/src/index.js`; `worker/src/nexus_room.js`; `worker/NEXUS_PROTOCOL.md` | `test/nexus_online_client_test.dart`; `worker/test/nexus_rules.test.mjs`; Worker CI local Durable Object smoke in `.github/workflows/worker-ci.yml` | **Automated integration baseline covered.** Two independent physical Android devices and live-network validation remain |
| QUEUE-01 | Public casual matchmaking, format pairing, ticket polling and cancellation | `lib/online/nexus_online_client.dart`; `lib/screens/nexus_online_lobby_screen.dart`; `worker/src/index.js`; matchmaking Durable Object implementation | Worker CI queue/room smoke and lobby/client source | **Casual queue implemented.** Load, race/cancellation, fairness and device tests remain. This is not Ranked |
| REPLAY-01 | Versioned event persistence, participant-only retrieval and deterministic board playback | `lib/game/nexus/nexus_replay_engine.dart`; `lib/screens/nexus_replay_screen.dart`; `lib/online/nexus_online_client.dart`; `worker/src/nexus_room.js`; `worker/src/index.js`; `worker/migrations/0003_nexus_match_history.sql`; `worker/migrations/0004_nexus_replay_events.sql` | `test/nexus_replay_engine_test.dart`; `test/nexus_online_client_test.dart`; Worker integration smoke and replay authorization tests | **Core implemented.** Validate complete match playback from two real devices and test older ruleset compatibility |
| PROFILE-01 | Player-token identity, profile snapshot, local profile and match history | `lib/game/player_profile.dart`; `lib/screens/onboarding_screen.dart`; `lib/screens/profile_screen.dart`; `lib/screens/profile_editor_screen.dart`; Worker profile routes in `worker/src/index.js` | `test/match_repository_test.dart`; Worker CI profile smoke | **Partial.** Email/Google authentication, verified recovery, account linking, session revocation and deletion/export are missing |
| SOCIAL-01 | Friends, NEXUS friend invites, presence, block/report and privacy | `lib/screens/friends_screen.dart`; legacy social routes in `worker/src/index.js`; NEXUS private invite-code flow in lobby/client | Existing general repository tests; no dedicated NEXUS friend invite/block/report test suite located | **Partial / legacy-dependent.** NEXUS-native friend invites, block/report and privacy controls require implementation and authorization tests |
| LOCAL-01 | Arabic, English, French, Spanish, Portuguese and Japanese resources and RTL | `lib/l10n/translations.dart`; `lib/app.dart` localization delegates | `test/localization_test.dart` | **Partial.** Six locales and selected translated screens exist; full-screen translation completeness and RTL visual QA are not proven |
| ACCESS-01 | Text scaling, semantics, contrast, reduced motion, sound/haptics and settings | `lib/accessibility_preferences.dart`; `lib/screens/accessibility_settings_screen.dart`; `lib/app.dart`; `lib/screens/entry_gate.dart`; `lib/screens/home_screen.dart` | `test/nexus_navigation_test.dart` verifies persisted preferences; `test/nexus_board_accessibility_test.dart` verifies the labelled board and 37 coordinate actions (CI pending) | **Partial.** Display/feedback preferences and global contrast/tap-target foundations are implemented. Full TalkBack traversal/announcement, all custom hit-target audit, gameplay sound/haptic coverage, palette contrast measurement and physical-device QA remain open |
| PROG-01 | Ranked rating, seasons, cosmetic inventory/rewards and competitive economy | No NEXUS-complete implementation located; legacy XP/rating/profile code is not equivalent | No NEXUS ranked/season/economy test suite located | **Missing for NEXUS.** Keep ranked disabled until server rating, eligibility, anti-abuse and season/reward contracts exist |
| DAILY-01 | Shared deterministic NEXUS daily puzzle | Existing `lib/screens/daily_challenge_screen.dart` and legacy profile challenge data; NEXUS puzzle primitives in `nexus_trials.dart` | `test/match_repository_test.dart` covers legacy daily challenge tracking; no NEXUS daily-puzzle test located | **Missing as NEXUS feature.** Reuse the NEXUS engine and define server/date seed, retries and best-result policy |
| RELEASE-01 | Android release build, Worker bundle/tests, two-device online validation | `.github/workflows/flutter-ci.yml`; `.github/workflows/worker-ci.yml`; `game/NEXUS_ANDROID_TWO_DEVICE_TEST.md` | Flutter CI runs analyze/tests/release APK; Worker CI runs npm tests, dry-run bundle and local DO smoke | **CI automation exists; release gate open.** Physical Android QA, security review, accessibility and complete product flow validation still required |

## 3. Core source map

### Dart domain
- `nexus_types.dart`: player/force/action enums, axial coordinate and node types, action and rule-error types.
- `nexus_state.dart`: immutable match-state data, move/destruction records and temporary TIDE link state.
- `nexus_engine.dart`: initial board, legal action validation, resource spending, turn advancement, connectivity and action application.
- `nexus_abilities.dart`: force ability validation and resolution.
- `nexus_objectives.dart`: formation detection and formation reward state.
- `nexus_adjudicator.dart`: terminal victory/forfeit resolution.
- `nexus_clock.dart`: local match formats, clocks, round judging and tie-breaks.
- `nexus_ai.dart`: legal action selection, difficulty/search and persona evaluation.
- `nexus_replay_engine.dart`: reconstructs state from the versioned server event stream.
- `nexus_trials.dart`: authored puzzle catalogue, objectives and progress model.

### Authoritative Worker
- `worker/src/nexus_rules.js`: server-side board, action, ability, connectivity, formation and victory logic.
- `worker/src/nexus_clock.js`: server clock formats, relay-time integration, judge cards and tie-breaks.
- `worker/src/nexus_room.js`: NEXUS Durable Object room lifecycle, authenticated seats, WebSocket commands, reconnect, clock alarms, events and result persistence.
- `worker/src/index.js`: HTTP routing, player-token/profile endpoints, room/matchmaking APIs and legacy v1 compatibility.
- `worker/wrangler.jsonc`: Worker and Durable Object bindings/configuration.
- `worker/migrations/0001_initial_schema.sql` and `0002_friend_challenges.sql`: existing player/friend schema; `0003_nexus_match_history.sql` and `0004_nexus_replay_events.sql`: additive NEXUS match/replay storage.

### Client experience
- `lib/app.dart`: app theme, locale state and localization delegates.
- `lib/screens/home_screen.dart`: current home/dashboard and entry points.
- `lib/screens/nexus_force_selection_screen.dart`: force pair selection.
- `lib/screens/nexus_match_screen.dart`: local/AI match UI.
- `lib/screens/nexus_online_lobby_screen.dart`: private room and casual queue UI.
- `lib/screens/nexus_online_match_screen.dart`: authoritative online match UI.
- `lib/screens/nexus_trials_screen.dart` and `nexus_tutorial_screen.dart`: Trials and tutorial.
- `lib/screens/nexus_replay_screen.dart`: event replay UI.
- `lib/screens/profile_screen.dart`, `profile_editor_screen.dart`, `onboarding_screen.dart`: profile/onboarding.
- `lib/screens/friends_screen.dart` and `daily_challenge_screen.dart`: existing social and daily flows; these are not evidence of complete NEXUS-native social or Daily Anomaly systems.

## 4. Test-to-requirement map

| Test file | What it directly verifies |
|---|---|
| `test/nexus_engine_test.dart` | Core geometry, action rules and engine state transitions |
| `test/nexus_objectives_test.dart` | Formation geometry, detection and reward rules |
| `test/nexus_abilities_test.dart` | Six force ability behavior, legality, costs and cooldowns |
| `test/nexus_adjudicator_test.dart` | Dominance response window, Core Collapse, surrender and forfeits |
| `test/nexus_clock_test.dart` | Format timing, action deadlines, personal banks and round boundaries |
| `test/nexus_ai_test.dart` | Legal actions, deterministic behavior, levels and personas |
| `test/nexus_balance_simulation_test.dart` | Deterministic force-pair and persona tournament proxies |
| `test/nexus_trials_test.dart` | Authored solutions, force missions, stars and sequential unlocks |
| `test/nexus_parity_vectors_test.dart` | Shared JSON scenarios replayed by Dart against the Worker implementation |
| `test/nexus_scorecard_parity_test.dart` | Shared scorecard/tie-break fixture parity |
| `test/nexus_replay_engine_test.dart` | Event replay, timeout waits, round snapshots and Sudden Convergence reset |
| `test/nexus_online_client_test.dart` | Client API/queue/room/replay protocol behavior |
| `test/localization_test.dart` | Locale availability and selected translated/RTL widget behavior |
| `test/match_repository_test.dart` | Legacy/local profile history, XP, achievements and daily challenge persistence |
| `worker/test/nexus_rules.test.mjs` | Worker NEXUS rule engine, abilities, formations, victory and shared action vectors |
| `worker/test/nexus_clock.test.mjs` | Worker clocks, scorecards, disconnect boundary and shared scoring/tie-break vectors |

The test inventory contains no dedicated widget-test suites for the complete NEXUS home → setup → match → result, lobby → online match, Trials and replay user journeys. Engine tests cannot substitute for these screen-flow tests.

## 5. Verified gaps and risks

1. **AI tournament evidence is not yet balance approval.** The current test performs 900 matches per persona (4,500 total), 24 decisions per match. It records both seats and force-pair splits. Results are a short turn-step proxy; the reported strong seat skew must be isolated before changing persona weights or force rules.
2. **The historical audit text contains superseded tournament counts.** Earlier entries refer to 2,250 persona matches / 12 decisions and a separate 450-match force sweep / 32 decisions. The current test source defines 4,500 persona matches / 24 decisions. Treat the current test source and its matching CI log as authoritative for the current benchmark; old audit entries need to be marked historical.
3. **NEXUS UI coverage is weaker than engine coverage.** Initial Home/Setup/Force Selection and Trials catalogue/hint widget journeys have now been added in `test/nexus_navigation_test.dart`; CI verification is pending. Online lobby/match, match result, replay, compact layout and accessibility semantics still need coverage.
4. **Authentication is a player-token/guest model, not the GDD email/Google account lifecycle.** No secure email verification, password reset or Google identity provider flow was located.
5. **Existing friends and daily challenge screens are legacy/general systems.** They do not prove NEXUS-native friend invitations, safety controls or a shared daily NEXUS puzzle.
6. **Settings/accessibility/audio are incomplete.** No dedicated NEXUS settings screen or complete persisted sound/haptics/reduced-motion implementation was located. Localization delegates alone do not prove full accessibility.
7. **Ranked, seasons and NEXUS cosmetic inventory are absent.** Public casual queue must not be labelled Ranked.
8. **Physical-device and production checks remain external.** CI's local Durable Object smoke does not prove real mobile network behavior; static source inspection does not prove current production health.

## 6. Execution sequence derived from the traceability gaps

### A0 — Reconcile source-of-truth documents
- Mark the stale tournament section in the implementation audit as historical and point it to the 4,500-match source test.
- Keep provisional GDD values visibly provisional.
- Link this traceability matrix from the Master Specification, Feature Completion Matrix and README.

### A1 — Fix benchmark validity before balance tuning
- Audit seat assignment, actor persona switching, sampling horizon and end-of-match scoring in `test/nexus_balance_simulation_test.dart`.
- Add a minimal synthetic symmetry test: mirrored starting state and mirrored seat assignment should not systematically favor one seat.
- Compare identical benchmark configurations before/after the fix; do not adjust production force rules until the benchmark itself is trustworthy.

### A2 — Add NEXUS UI acceptance tests
- Test Home → Force Selection → Local Match → Result.
- Test Private Room create/join → Online Match → Result/Replay.
- Test Public Queue → Cancel and Queue → Match.
- Test Trials objectives, hints, retry and persistence.
- Assert every visible primary control navigates or mutates the expected state; assert no dead controls.

### A3 — Close NEXUS-native product gaps
- Implement guest recovery and account linking before email/Google expansion.
- Add NEXUS friend invites, block/report and privacy rules.
- Add shared Daily Anomaly from the NEXUS engine.
- Add persisted settings and accessibility controls, then complete localization/RTL QA.

### A4 — Competitive/release gates
- Implement ranked only after rating, anti-smurf, AFK/disconnect and abuse policy.
- Implement seasons/rewards as server-authoritative, idempotent, cosmetic-only systems.
- Run same-candidate two-device Android validation, security review and full release checklist.

## 7. Audit boundaries

- No production Worker deployment, D1 mutation or Durable Object namespace change was performed in this traceability pass.
- No source game rules, player data or runtime code were modified.
- This mapping reflects the checked-in `main` tree at audit time. Re-run it when source paths, tests or protocol versions change.
