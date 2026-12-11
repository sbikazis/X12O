# X12O UI Interaction Acceptance Matrix

**Purpose:** Track every visible navigation path and interactive control separately from engine/unit coverage. A control is not accepted merely because it renders; its enabled/disabled state, action, resulting state, and error path must be verified.

**Current verification (2026-12-11):** Flutter CI run [48814020696](https://github.com/sbikazis/X12O/actions/runs/48814020696) passed on `b9f4213`: `flutter analyze`, the complete Flutter test suite (including Replay timeline navigation, autoplay, pause, and retry recovery), Android Release build, and APK artifact upload. Automated checks do not replace the physical-device gates below.

## Screen-by-screen control inventory

| Screen / journey | Visible interactive controls | Automated coverage in repository | Remaining acceptance |
|---|---|---|---|
| Home | Profile/avatar entry, language menu, accessibility settings, primary NEXUS entry, Daily Challenge, Friends, Profile card, NEXUS Trials, Classic Rulebook | Home → Setup → NEXUS; settings, Daily Challenge, Trials and Rulebook destinations | Verify profile entry and locale menu selection; verify Friends route under deterministic API stubs; test small/large display sizes |
| Match Setup | Local / AI / Online opponent cards, Change Rival, NEXUS / Classic / Dominion mode cards | Local Classic, Local Dominion, Online Classic and Online NEXUS routes; Home → Local → NEXUS | Verify Change Rival state reset, AI-to-Classic/Dominion routes and all disabled/loading states |
| Force Selection | How to Play, match format, AI difficulty, AI persona, six force cards, continue/enter | AI exactly-two-forces guard; local Alpha/Beta two-player selection and match entry; guide route | Verify all four format options, every force selection/deselection and AI difficulty/persona changes |
| Tutorial | Back, Continue, final Ready | Seven-step forward traversal, backward navigation and completion | Verify semantics announcements and reduced-motion behavior |
| Local NEXUS Match | 37 board cells, guide, surrender, restart, Wait, End Turn, action/ability selection, target selection/cancel | Board semantics expose 37 coordinate actions; Wait/End Turn, guide, surrender-cancel and restart widget paths | Exercise every legal/illegal action and ability, surrender confirmation, victory/draw/result state, clock expiry and restart after finished match |
| NEXUS Trials | Back, Field Guide, trial cards, Hint, Reset, action/force choices, Next Trial | Catalogue → first operation → Hint | Verify Reset, all eleven trial completion paths, force-action puzzles, progression persistence, locked/unlocked card states and Next Trial |
| NEXUS Online Lobby | Guide, six force chips, format selector, Create Private Room, Find Public Rival, Cancel, Copy Code, join-code field, Join Room | Initial form controls and code-length enablement; client protocol/queue parsing covered by unit tests | Mock successful create/join/queue/cancel/copy/error responses; verify waiting-room and match navigation; two-device validation remains mandatory |
| NEXUS Online Match | Board actions, ability actions, clock, reconnect/leave and result controls | Worker local Durable Object smoke uses two authenticated seats on independent WebSockets for synchronized actions/abilities, stale-command resync, disconnect/reconnect, 45-second forfeit and replay persistence; Flutter tests cover rival-presence message parsing and the UI displays OFFLINE on disconnect | Physical two-device checks for background/resume, real network switching, round transition, action timeout and full replay playback |
| Replay | Retry, timeline scrubber, previous/next, play/pause/autoplay | Deterministic widget fixture verifies timeline seeking, autoplay progression and stopping, and recovery after a failed load; replay engine/event-order unit tests remain in place | Add explicit empty/unsupported-version UI states if those states are supported by the product contract; verify a replay opened from a real completed two-device match |
| Player Profile | Edit, refresh, match history, replay entry, cloud ladder refresh | Profile edit route smoke test | Verify profile history, cloud success/error, replay links and stale/empty states |
| Profile Editor | Photo picker, remove photo, name/title/country/region/bio, Save | Local profile edit/save and persistence smoke test | Mock photo picker/crop, remove photo, country selection, empty-name validation and offline/cloud-sync outcomes |
| Friends | Refresh, search/clear, send request, accept/decline, challenge, remove friend, join match | Search input and refresh smoke test | Mock every server response and verify pending/accepted/declined/duplicate/error states; no live friend mutation claimed |
| Daily Challenge | Play Classic, progress/streak/reward states | Home route smoke test | Verify play/return, reward once-only behavior, daily rollover and completed-state button behavior |
| Classic Game | Back, Field Guide, Reset, board cells, move controls, result dialog, play again, return to base | Legacy engine/rule unit tests | Widget journey for board moves, AI, result actions and all dialogs |
| Dominion / Arena | Back, AI difficulty menu, Tactical Academy, Field Guide, board cells, six ability controls, cancel target, reset, play again | Arena engine/simulation tests; setup route | Widget tests for each ability, legal/illegal targets, energy/AP disabled states, academy/guide routes, result and restart |
| Onboarding / Avatar Crop | Profile fields, country, photo selection/crop, back/continue/finish | No full widget journey claimed | Test each control, persistence, cancellation and platform picker failure |

## Evidence-backed current widget coverage

- `test/nexus_navigation_test.dart`: Home → Setup → NEXUS, Home secondary destinations, Trials hint, accessibility switches, preference persistence and reset.
- `test/nexus_journey_interaction_test.dart`: seven-step tutorial, both-player force selection, local match action buttons, match toolbar actions, online lobby form validation and all four primary setup branches.
- `test/nexus_board_accessibility_test.dart`: labelled NEXUS board and 37 coordinate-based semantic actions.
- `test/profile_journey_interaction_test.dart`: profile edit/save, profile edit entry, Friends search and refresh smoke paths.
- `test/nexus_replay_screen_test.dart`: deterministic Replay controls, timeline jump, autoplay completion, and retry-after-load-failure recovery; passed in Flutter CI run `48814020696`.
- Existing engine/client suites cover game rules, abilities, AI, clock, replay event parsing, online protocol parsing and server parity. They do not replace screen interaction tests.

## Release acceptance gates

1. Latest main commit passes `flutter analyze`, all Flutter tests and Android Release build.
2. No visible control is inert without an explicit disabled/loading reason; every interactive control has a tested state transition or a documented external integration test.
3. Every async action has success, empty, loading, timeout and error-path coverage.
4. Physical-device checks cover compact screens, text scaling, TalkBack, touch targets and reduced motion.
5. Two independent Android devices complete private/public match, reconnect, clock/round transitions, result and replay.

**Status:** Partial, with the current Flutter CI gate green. Replay's core widget controls now have deterministic coverage. Remote friend mutations, complete online match/reconnect/result journeys, and physical Android validation remain open; do not interpret this as full product release approval.
