# X12O — THE NEXUS Implementation Audit

**Audit date:** 2026-12-03  
**Source of truth:** `game/X12O_THE_NEXUS_GDD.md`  
**Scope:** default branch `main`; repository tree, Flutter/Dart implementation, Worker/DO implementation, tests, and release workflow.  
**Status rule:** “Implemented” means code exists; it does not imply complete product QA or two-device validation.

## Executive finding

The repository contains a substantial NEXUS rules engine, a local/AI match flow, a private-room authoritative online protocol, a tutorial, player profile infrastructure, and passing automated checks. It is **not yet feature-complete against the GDD**. The older Classic/Arena product is still visible in app navigation, translations and documentation; the NEXUS experience has not replaced the full application information architecture.

Latest verified online-cycle evidence: Worker CI run `46976184144` passed on commit `c626080d`. Its local Durable Object smoke test uses two authenticated player tokens and separate WebSocket connections, verifies disconnect/reconnect recovery, then runs a full 45-second disconnect-grace expiry while the disconnected player owns the turn. It confirms the authoritative forfeit, persisted D1 replay events and final `match_finished` event. Worker unit tests also cover exact round-buzzer and personal-bank boundaries, the exact 45-second grace boundary, and wall-clock rollback. Flutter CI run `46976995810` passed `flutter analyze`, the complete Flutter test suite, Android release APK build, and artifact upload on commit `fe6cd0c7`; artifact `x12o-release-apk` is available from the run until 2026-12-16. A two-device physical Android test protocol is now documented in `game/NEXUS_ANDROID_TWO_DEVICE_TEST.md`. No production Worker deployment was made for these changes.

The 450-match AI sweep covers every two-force pairing, both starting seats and 32 decisions per match, sampling the official scorecard with one simulation time unit per accepted action. This remains a turn-step proxy, not real wall-clock/round-clock simulation.

## Requirement matrix

| GDD area | Current evidence | Audit status | Required work / release gate |
|---|---|---|---|
| Product identity / navigation | Home hero presents THE NEXUS and its 37-cell board; Match Setup places NEXUS first; first-run onboarding now teaches NEXUS rules instead of the old 12×12 rules | **Primary identity aligned; legacy modes remain accessible** | Finish NEXUS-first navigation and clearly label Classic/Dominion as legacy compatibility modes |
| Hex board / anchors / relays | Radius-3 geometry, anchors, starting nodes and seven relays are checked against the shared Dart/Worker fixture | **Parity baseline implemented** | Expand geometry property tests for all coordinates, neighbour sets, occupancy and board edges |
| Core actions / AP / Energy / connectivity | Pure Dart and Worker engines replay the same versioned fixture at `test/fixtures/nexus_parity_vectors.json`; cases cover geometry, deployment, wait/turn cycling, energy regeneration, connectivity, fortify, shield consumption/overcharge retaliation, strike destruction and all six forces | **Core parity baseline implemented; CI passed** | Expand shared vectors to invalid commands, victory adjudication, scoring and round-clock boundaries; add generated/property tests |
| Six forces | Shared Dart/Worker fixtures now replay all six force powers, including both TIDE-to-anchor and TIDE-to-connected-node reconnection. TIDE graph traversal now follows temporary links bidirectionally in both engines. | **Core parity baseline implemented; TIDE node-link regression fixed and covered** | Expand interaction matrix for shields/overcharge retaliation, TIDE expiry, LIFE occupied-cell fallback, CHAOS/CROWN warding, cooldown resets and invalid targets |
| Constellations | TRIAD/BRIDGE/CROWN detection and round scoring exist. TRIAD now grants +1 Energy once per player per round; BRIDGE grants one next MOVE at 0 Energy cost. Both rewards are implemented in Dart and Worker, including zero-Energy move availability, per-round reset, no TRIAD farming, and BRIDGE formation across a CHAOS-suppressed Relay. Worker CI run `47110999042` passed unit tests, bundle and local Durable Object integration. | **Reward implementation added; Worker CI passed; Flutter CI pending** | Prove full Dart/server parity with shared reward vectors; test all rotations/reflections, simultaneous formations, and round reset boundaries |
| Victory / adjudication | Dominance, collapse, surrender and scorecard code exist | **Implemented core; needs edge-case validation** | Add exhaustive adjudication tests and cross-runtime test vectors |
| Match formats / clocks | Four formats, round clock, personal bank, action deadline and scorecards exist in client/server. Worker unit tests verify exact round-buzzer and personal-bank boundaries, ensure time is not charged beyond the buzzer, and prevent duplicate charging after wall-clock rollback. | **Clock boundary tests passed; physical-device validation pending** | Verify buzzer race, banks, break, alternating starter and action timeout on two physical devices |
| Disconnect policy | Local Durable Object integration smoke uses two authenticated seats and independent WebSockets. It verifies same-seat reconnect recovery, then waits the full 45 seconds with the disconnected seat active and confirms the alarm awards the correct forfeit. Unit tests verify the exact millisecond grace boundary. D1 replay includes disconnect, actions, forfeit and final result. | **Automated end-to-end Worker gate passed; physical-device gate remains** | Repeat reconnect/forfeit verification on two physical devices and confirm network transitions under real mobile operating systems |
| AI Arena | Four selectable levels exist in local AI setup: INITIATE/STRATEGIST use distinct heuristic weights; COMMANDER adds opponent-response search; NEXUS adds bounded two-action lookahead with alpha-beta pruning. Advanced search evaluates opponent force abilities as well as ordinary actions. Five selectable evaluation personas exist: BALANCED, CONQUEROR (Relay expansion), WARDEN (survival/shields), DISRUPTOR (enemy-network pressure), and ARCHITECT (connected formations). AI uses shared legal-action/ability engines. | **Partial; CI simulation sweep passed** | Flutter CI passed a deterministic sweep of 450 matches: all 15 two-force combinations for each side, every pairing, both first-player positions, and 32 decisions per match; also covers persona legal/deterministic choices. The updated sweep now uses the official 100-point judge scorecard, time-integrated ownership/network sampling, and the same tactical-impact event weights as the match flow, with one simulated time unit per accepted decision. This is still a turn-step proxy rather than real wall-clock/round-clock simulation. Still add format-aware tournament simulations, force-pair win-rate reporting, tune difficulty/think-time on devices, and validate strategic quality before claiming balance |
| NEXUS Trials / tactical puzzles | Legacy training/puzzle screens exist; NEXUS tutorial exists | **Partial** | Add authored NEXUS lessons and tactical puzzle data using the NEXUS ruleset |
| Private NEXUS rooms | Authenticated create/join, two force choices, server-authoritative WebSocket state, local Durable Object two-seat smoke, disconnect grace expiry, persistence and participant replay are exercised in CI. | **Automated integration gate passed; physical-device validation pending** | Two physical devices; reconnect, clock expiry, round transition, duplicate/stale commands and background/resume behavior |
| Public NEXUS matchmaking / Ranked | Public casual queue now supports authenticated join, format-specific pairing, ticket polling/cancellation and automatic room creation through the preserved MATCHMAKING Durable Object; Flutter lobby exposes Find Public Rival and cancellation. | **Public casual matchmaking implemented; Ranked partial** | Add rating/ELO updates, anti-smurf and abuse controls, disconnect/AFK queue policy, broader fair-pairing rules and ranked eligibility gates |
| Email / Google authentication | Current player identity is a generated player token; Worker has no email verification/password reset/Google identity flow | **Not implemented** | Secure email/password, verification, reset, Google sign-in, revocable sessions, rate limits, account linking and deletion/export |
| Guest linking | Local/cloud guest token infrastructure exists | **Partial** | Explicit guest-to-email/Google linking with conflict-safe progress preservation and tests |
| Onboarding | Profile setup includes a live language selector, searchable localized country picker with flags, and four NEXUS lessons. Avatar selection now opens a circular crop editor with drag repositioning and pinch zoom; the same editor is available in profile editing | **Partial; Flutter analyze/tests passed** | Add guest account linking, a fuller interactive tutorial handoff and account-backed profile sync |
| Profile | Local profile, avatar path, XP/stats, cloud player snapshot and history are present | **Partial** | Peak/current rating, join date, favourite force pairs, relay/tactical stats, season badges, privacy/invite controls |
| Social | Friends, player discovery and friend challenges exist in legacy backend/app | **Partial** | Integrate NEXUS invites, block/report, presence/privacy controls and reliable private NEXUS friend invites |
| Match history / replay | Server records versioned ordered events (match start, actions, abilities, disconnect/reconnect, timeouts, round scorecards, Sudden Convergence reset and match finish); completed events persist in D1. Flutter replay applies the authoritative Sudden Convergence snapshot and replays timeout waits while presence events remain board-neutral. CI verifies the completed disconnect-forfeit event stream is persisted and participant-only replay access is enforced. | **Replay regression tests and Worker persistence smoke passed; physical completed-match playback remains** | Add richer tactical explanations and validate playback from a real two-device match; abandoned/in-progress replay retention remains out of scope |
| Seasons / rewards / cosmetics | Legacy XP/achievements and rating exist; no complete NEXUS seasons/cosmetic inventory system found | **Not implemented for NEXUS** | Seasons, lifetime/peak rating, fair cosmetic-only rewards and audited balances |
| Daily Anomaly | Existing daily challenge is legacy/local | **Partial / wrong ruleset** | Deterministic shared NEXUS puzzle per day, retry and best-result recording, no ranked impact |
| Localization | Six locales are declared; NEXUS home and onboarding copy plus country/avatar controls have Arabic, French, Japanese, Spanish and Portuguese translations with English source strings. Country names are localized by the country picker delegate | **Partial / incomplete** | Complete translation of all NEXUS screens, automated missing-key checks, Arabic RTL visual QA, formatting, screen-reader labels and compact-screen layouts |
| Accessibility / settings | Flutter localization delegates provide directionality; no complete GDD settings system found | **Partial** | Working sound/music, haptics, motion, text scaling, contrast, screen-reader, privacy, notifications, security and account controls |
| Visual/audio game feel | Premium dark palette and animated board/UI components exist; sound settings/audio system not found in audited tree | **Partial** | Consistent NEXUS design system, responsive board-first layout, purposeful animation/audio/haptics and reduced-motion support |
| Balance simulation | Existing simulation tests are for legacy Arena; NEXUS AI tests only check legality and determinism | **Not implemented** | Simulate force pairs, both starts, formats and strategy personas; publish metrics and versioned tuning decisions |
| Android release | Flutter CI run `46976995810` passed analyze, full Flutter tests, Android release APK build and artifact upload for commit `fe6cd0c7` | **Automated gate passed; device QA pending** | Install the same candidate APK on two real devices; verify background/resume, network recovery, performance, battery, accessibility and install/update behavior |
| Online release gate | Worker CI local Durable Object test verifies two authenticated seats, separate WebSockets, reconnect, full 45-second expiry, forfeit and persisted replay. `game/NEXUS_ANDROID_TWO_DEVICE_TEST.md` defines AND-01 through AND-07 for physical devices. | **Prepared; not cleared** | Execute AND-01 through AND-07 on two physical Android devices using the same candidate APK; do not label production-ready before it passes |

## 2026-12-03 implementation delta

- Implemented the GDD's previously missing TRIAD and BRIDGE gameplay rewards in both the local Dart engine and authoritative Worker rules.
- TRIAD grants one Energy, capped at 6, only on the first formation completion per player per round.
- BRIDGE grants exactly one subsequent MOVE with zero Energy cost; the discount remains available across turns, is consumed only by MOVE, and is cleared at the round boundary.
- A CHAOS-suppressed Relay still participates in connected formation geometry; suppression affects Relay control/scoring, not the physical node formation.
- Added Dart and Worker regression tests for the rewards, zero-Energy movement, repeated TRIAD prevention, and suppressed-Relay BRIDGE geometry.
- Worker CI run `47110999042` passed, including unit tests, Worker bundle and local Durable Object integration. Flutter CI for the latest corresponding Dart changes is still pending; do not mark this slice fully verified until it passes.

## Confirmed implementation constraints

- Preserve existing `MATCHMAKING` and `MATCH_ROOMS` Durable Object namespaces and their IDs.
- Preserve the existing production D1 database and player/friend/history data. Use additive forward migrations only.
- Preserve legacy Classic/Arena engines and old replay compatibility until a migration plan is approved.
- Do not touch Pubget's `pubget-media` R2 bucket.
- Keep NEXUS server-authoritative. Never accept client-supplied winner, score, clock or board as authoritative.
- Balance parameters in GDD sections 6, 9, 10 and 19 remain provisional until simulation evidence exists.

## Execution order

1. **Audit + product truth:** keep repository documentation and app entry points honest about the NEXUS transition.
2. **Rules parity and quality:** shared Dart/server test vectors, edge cases, replayable event IDs, clock/disconnect correctness.
3. **AI and balance:** four AI levels, strategic personas, reproducible simulations and tuning report.
4. **NEXUS product UX:** full home/play/training/profile/settings/localization/accessibility experience; no dead controls.
5. **Accounts and social:** email/Google, guest linking, privacy, NEXUS invites and player identity.
6. **Competitive ecosystem:** NEXUS matchmaking/ranked/seasons/daily anomaly/rewards.
7. **Release validation:** two-device online QA, Android device QA, security and store gates.

## Evidence limitations

This is a source-tree and implementation audit, not a complete runtime QA report. Features marked “implemented core” require their stated edge-case, parity, or device gates before being treated as release-ready. Numeric game balance has not been proven.
