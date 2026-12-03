# X12O — THE NEXUS MASTER SPECIFICATION

- **Version:** 1.0 (consolidated implementation baseline)
- **Date:** 2026-12-03
- **Repository:** `sbikazis/X12O`
- **Status:** Living product specification; not a declaration of feature completion
- **Primary platform:** Android (Flutter)
- **Tagline:** *Every connection changes the universe.*

> This document is the product-level index and acceptance contract for THE NEXUS. The detailed game rules remain in [the Game Design Document](X12O_THE_NEXUS_GDD.md). Implementation status is tracked separately in [the implementation audit](NEXUS_IMPLEMENTATION_AUDIT.md). A feature is not complete merely because a screen or partial code path exists: its acceptance criteria, automated tests, and applicable runtime/release gates must pass.

## 1. Product definition

THE NEXUS is a premium, deterministic, two-player cosmic hex strategy game. Players construct connected node networks, control Relays, disrupt enemy topology and combine two of six asymmetric cosmic forces. The intended experience is approachable in the first match, strategically deep over repeated play, fair in competitive modes, and visually distinctive.

### Product principles
1. Rules and match outcomes are deterministic and explainable.
2. Online state, legal actions, clocks, scoring and results are server-authoritative.
3. Competitive advantages must never be sold.
4. Board readability outranks decorative effects.
5. Every visible control must perform its stated action or be clearly unavailable.
6. Legacy Classic/Arena compatibility must be preserved until an explicit migration plan is approved.
7. Balance claims require reproducible simulation evidence; short turn-step proxies are not real-time match proof.

## 2. Source-of-truth hierarchy

When documents disagree, resolve in this order:
1. This Master Specification for product scope, acceptance gates and cross-system dependencies.
2. `X12O_THE_NEXUS_GDD.md` for exact board geometry, rules, abilities, formations, scoring, formats and adjudication.
3. `NEXUS_IMPLEMENTATION_AUDIT.md` for what source code and tests currently demonstrate.
4. Feature-specific technical documents and test vectors for implementation contracts.
5. UI copy and legacy documentation must not override the rules above.

Any rule change must update the GDD, Dart engine, Worker engine, shared vectors, replay semantics and relevant tests together.

## 3. Core game rules

The authoritative detailed rule reference is GDD sections 3–10. The approved baseline includes:
- Radius-3 axial hex board: 37 cells, 28 normal cells, seven Relays and two immutable Anchors.
- Connected CORE NODE network, one hit point, optional single Shield.
- Two AP per turn; Energy starts at 3, caps at 6 and normally regenerates by 2 at the start of later turns.
- DEPLOY, MOVE, STRIKE, FORTIFY and WAIT.
- Six force abilities: VOID displacement, TIDE reconnection, NOVA overcharge, LIFE restoration, CHAOS Relay suppression and CHRONOS echo.
- TRIAD, BRIDGE and CROWN formations with once-per-type/player/round reward limits.
- Relay control, NEXUS DOMINANCE, CORE COLLAPSE, surrender, forfeit and judge-score victory.
- QUICK RIFT, STANDARD NEXUS, CHAMPION'S RIFT and ENDLESS CONVERGENCE formats.
- Server-owned round clocks, personal thinking banks, action deadline and 45-second reconnect target.
- 100-point judge card and deterministic multi-round tie-break order.

All numeric tuning values explicitly described as provisional in the GDD remain provisional until the relevant simulations and review gates are complete.

## 4. Forces, AI and competitive fairness

### Force roster
| Force | Tactical identity | Ability |
|---|---|---|
| VOID | Spatial displacement | DISPLACEMENT |
| TIDE | Network reconnection | RECONNECTION |
| NOVA | Defensive counter-energy | OVERCHARGE |
| LIFE | Recovery | RESTORATION |
| CHAOS | Relay denial | DISRUPTION |
| CHRONOS | Temporal repositioning | ECHO |

### AI product contract
- Four difficulty levels: INITIATE, STRATEGIST, COMMANDER and NEXUS.
- Five personas: BALANCED, CONQUEROR, WARDEN, DISRUPTOR and ARCHITECT.
- Every chosen action must be legal under the shared rules engine.
- Equivalent state + seed/configuration must produce deterministic decisions.
- Difficulty must change decision quality/search depth, not cheat with hidden resources or illegal information.
- Persona identity must be measurable and must not destabilize legal play.
- AI benchmark reports must identify opponent persona, force pair, starting seat, number of matches, decisions/rounds, scoring method and limitations.
- A balance change is accepted only after before/after runs with identical benchmark configuration and no material regression in legality, determinism or force-pair fairness.

### Ranked fairness gates
Ranked must remain disabled until server-authoritative rating updates, disconnect/AFK policy, abuse controls, anti-smurf strategy, replay integrity, format-aware balance and operational monitoring are accepted. Public casual matchmaking is not ranked.

## 5. Modes and progression

| Mode | Intended purpose | Acceptance contract |
|---|---|---|
| NEXUS TRIALS | Teach rules and tactical mastery | Authored legal puzzles, objective-based grading, hints, retry, progress persistence and accessible explanations |
| AI ARENA | Offline practice | Four difficulty levels, five personas, legal deterministic actions and stable match adjudication |
| QUICK RIFT | Short casual match | 1 × 5-minute round; correct buzzer and scorecard |
| STANDARD NEXUS | Core competitive-length match | 3 × 3-minute rounds; 30-second breaks; alternating starter |
| CHAMPION'S RIFT | Extended match | 3 × 5-minute rounds; 45-second breaks |
| ENDLESS CONVERGENCE | Long casual play | No round clock; personal bank, action deadline and documented ability cooldown |
| PRIVATE RIFTS | Play with a friend | Authenticated invite/create/join, server-owned state, reconnect and replay |
| PUBLIC CASUAL | Find an opponent | Queue ticket lifecycle, cancellation, compatible pairing and room creation |
| RANKED NEXUS | Rated competition | Locked until all ranked fairness and release gates pass |
| DAILY ANOMALY | Daily shared puzzle | Deterministic server/date puzzle, retry policy, best result and no ranked impact |

## 6. App information architecture and screen contracts

The NEXUS application must provide a coherent, NEXUS-first navigation structure. Legacy Classic/Arena entry points must not be presented as finished NEXUS features; retain them only where compatibility requires and label them honestly.

| Area | Required screens/states | Acceptance criteria |
|---|---|---|
| First launch | Welcome, language, country, guest identity, tutorial handoff | Clear consent and identity state; no dead-end onboarding; progress survives app restart |
| Home | NEXUS dashboard, play entry points, Trials, daily content, profile access | Clear primary action; visible online/offline state; no misleading locked/unfinished controls |
| Play | Mode selection, format selection, force selection, opponent/room flow | Rules and time format explained before queue/room; selection validated; cancellation works |
| Match | Board, action/ability selection, legal target feedback, AP/Energy, clocks, score, turn state | Board always readable; all actions explain cost and effect; server rejects stale/illegal commands; reconnect resumes authoritative state |
| Round break | Round scorecard, highlights, next-round state | Read-only board; no force changes; exact next-round timing and starter shown |
| Match result | Winner/draw, judge breakdown, key events, rematch/exit | Reproducible result and transparent score breakdown |
| Replay | Timeline, step, scrub, autoplay, event details | Only authorized participants can access private match replay; replay reproduces authoritative events |
| Trials | Campaign map, operation, hints, debrief, retry, stars | Legal real-engine puzzle actions; progression and best result persist |
| AI Arena | Difficulty, persona, force pair, match | All controls affect actual opponent configuration |
| Profile | Identity, avatar, stats, history, preferences | Data source and sync state clear; no false claims of account-backed sync |
| Friends/social | Search, friend requests, challenges, invites, block/report | Authenticated ownership, privacy controls, abuse/report path and reliable delivery |
| Settings | Language, sound, music, haptics, motion, accessibility, privacy, account | Every toggle works, persists and has a meaningful default |
| Competitive | Ranked queue, rating, season, leaderboard, rewards | Hidden/disabled until the competitive release gate passes |

Responsive layout must support compact Android phones, landscape board play where intended, text scaling, keyboard/screen-reader navigation and safe areas. Dialogs and overlays must not hide the board's critical legal/ownership/timer information.

## 7. Accounts, identity and data

### Identity lifecycle
- Guest identity must be explicit and recoverable.
- Guest-to-email/Google linking must preserve progress and resolve identity conflicts without silent data loss.
- Email/password requires verification, secure reset, rate limits and revocable sessions.
- Google sign-in must use verified provider identity and safe account linking.
- Account deletion/export and privacy disclosures must be available where required.
- Authentication tokens must never be logged or exposed to clients beyond their intended use.

### Player profile
Required product fields: stable player ID, display name, avatar, locale, country where voluntarily supplied, account/guest status, creation date, current/peak rating when ranked exists, match record, force-pair statistics, tactical statistics, progression and privacy settings. Do not fabricate unavailable metrics; mark pending sync.

### Data preservation
Preserve the production D1 database, player/friend/history data and existing Durable Object namespaces/IDs. Use additive forward migrations. Preserve old replay compatibility. Never perform destructive schema/data migration without backup, migration tests and explicit review.

## 8. Social and multiplayer

- Private room creation and joining must be authenticated and bound to participant identity.
- Public casual matchmaking must support queue creation, polling, cancellation, compatibility filters and automatic room creation.
- Server validates every command against current state/version; clients never submit authoritative winner, score, clock or board.
- Reconnect resumes the same seat and authoritative match state.
- Disconnect grace target is 45 seconds unless a mode-specific approved rule says otherwise.
- Private match history/replay is participant-authorized.
- Social release requires player discovery, friend lifecycle, private NEXUS invitations, block/report, privacy/presence settings and abuse handling.
- Online error states must distinguish retryable network failures, expired sessions, queue cancellation, opponent disconnect and server outage.

## 9. Progression, rewards and economy

- XP, achievements and profile progression must be explainable and idempotent.
- Seasons require start/end schedule, placement rules, rating snapshot policy, rewards, reset policy and historical archive.
- Cosmetics are visual-only; no gameplay/statistical advantage.
- Inventory and reward grants must be server-authoritative, idempotent and auditable.
- Daily Anomaly must use a deterministic shared puzzle and explicit retry/best-score policy.
- No monetized competitive advantage. Any future purchase flow requires separate product, platform-policy, privacy and refund specifications.

## 10. Visual, motion, audio and accessibility

### Visual direction
Deep-space navy/black, plasma cyan, nebula violet, stellar gold, controlled crimson, high-contrast silver/white. Premium cosmic science-fantasy, not childish. Board-first hierarchy and restrained layered surfaces.

### Motion and feedback
Every action needs clear immediate feedback: selection, legal target, accepted action, denied action, ability resolution, Relay capture/loss, formation reward, round boundary and match result. Motion must communicate state, never conceal it. Provide reduced-motion behavior.

### Audio and haptics
Separate music, ambience, effects and haptics controls; persist preferences; provide sensible mute defaults; respect OS interruption/focus and reduced-motion/accessibility settings. Audio cues must be supplementary, not the sole information channel. Current audio implementation is not verified complete.

### Accessibility
- Text scaling without clipped controls.
- Screen-reader names, roles, state and action hints.
- Contrast and non-colour ownership cues.
- Large touch targets and clear focus states.
- Reduced motion and haptic/audio controls.
- Localized number/time formatting and complete RTL validation for Arabic.
- No essential information conveyed only by sound, animation or colour.

## 11. Localization

Six declared locales do not mean the product is fully translated. Each screen must use localization resources; no user-facing hard-coded strings in production paths. Acceptance includes missing-key CI checks, plural/date/number formatting, translated validation/errors, Arabic RTL layout review, Japanese/Latin expansion checks, and screen-reader labels. English is the source locale; Arabic, French, Japanese, Spanish and Portuguese are required translation targets as currently declared by the app.

## 12. Security, privacy and operations

- Server-authoritative validation for every online state mutation.
- Authentication/authorization checks on every player, room, replay and social resource.
- Rate limits for identity, matchmaking, room commands, friend discovery and reports.
- Input schema validation, payload limits, replay/event ordering and idempotency keys.
- Secrets only in managed environment secrets; never commit credentials.
- Preserve production namespaces and D1 data; additive migrations only.
- Explicit outage recovery policy; server outages must not be misclassified as player forfeits.
- Logs must exclude credentials and unnecessary personal data.
- Define retention/deletion policies for account, match, replay and social data.
- Security review and abuse/AFK policy required before ranked.

## 13. Quality and acceptance strategy

### Required automated gates
1. Dart unit/property tests for geometry, actions, abilities, formations, victory, scorecards, clocks and replay.
2. Worker tests for matching server rules, authorization, persistence, clocks and Durable Object lifecycle.
3. Shared cross-runtime vectors for every rule and scoring edge case.
4. Deterministic AI legality and repeatability tests.
5. AI tournament with balanced seat assignments, force-pair splits and published limitations.
6. Localization missing-key and layout checks.
7. Flutter analyze, full Flutter tests and Android release APK build.
8. Worker tests, bundle/build checks and local Durable Object integration smoke.
9. Static security/dependency checks and migration tests where relevant.

### Required runtime/release gates
- Two independent Android devices/accounts complete full private match.
- Reconnect during active turn and confirm same-seat state recovery.
- Verify full 45-second disconnect expiry/forfeit and server-outage distinction.
- Verify round buzzer, personal bank, action timeout, break and next-round starter.
- Verify queue cancellation and public casual pairing.
- Verify background/resume, app update, network switching, performance, battery and accessibility.
- Validate a completed match replay from real online devices.
- Verify Arabic RTL and all declared locales on actual screen sizes.
- Confirm production endpoint/configuration and privacy/store disclosures.

See [Android two-device test protocol](NEXUS_ANDROID_TWO_DEVICE_TEST.md). Physical-device QA remains a release gate; automated CI does not replace it.

## 14. Feature completion matrix

Status vocabulary: **Implemented core** = code path exists; **Partial** = meaningful subset exists; **Not implemented** = no NEXUS-complete implementation verified; **Blocked by gate** = code exists but acceptance evidence is missing. The audit contains more detailed evidence and dates.

| Feature domain | Current status | Remaining acceptance work |
|---|---|---|
| Hex geometry and core actions | Implemented core | Expand property tests and full edge-case parity |
| Six force abilities | Implemented core | Full pair interactions, timing boundaries and cross-runtime vectors |
| Formations/rewards | Implemented core | Rotation/reflection and simultaneous formation property tests |
| Victory/judge/clock rules | Implemented core | Generated edge cases, replay equivalence and device timing |
| Match formats | Implemented core | Real-device round transition and exact clock race |
| AI levels/personas | Implemented core | Corrected benchmark, measured tuning, strategy differentiation |
| NEXUS Trials | Implemented core (11 operations) | Adaptive and cross-force tactical puzzles; daily puzzle |
| Private online rooms | Implemented core | Two-device end-to-end gate |
| Public casual matchmaking | Implemented core | Queue load/reliability, cancellation and device gate |
| Ranked | Not implemented as release-ready | Rating, eligibility, abuse, AFK, anti-smurf, fair matchmaking |
| Guest identity | Partial | Recovery and explicit linking with conflict-safe progress preservation |
| Email/Google auth | Not implemented | Full secure identity lifecycle |
| Profile | Partial | Account sync, complete stats, privacy and settings |
| Social/friends | Partial / legacy integration | NEXUS invites, block/report, presence and privacy |
| History/replay | Implemented core online event stream | Real completed-match playback and richer analysis |
| Seasons/rewards/cosmetics | Not implemented for NEXUS | Full server-authoritative cosmetic-only system |
| Daily Anomaly | Partial / legacy ruleset | Shared deterministic NEXUS puzzle and records |
| Localization | Partial | All-screen translation, RTL and missing-key gates |
| Accessibility | Partial | Full settings, semantics, scaling, contrast and reduced motion |
| Audio/haptics | Not verified complete | Implement and test settings + feedback |
| Visual polish | Partial | Consistent design system, responsive QA and motion pass |
| AI balance proof | Blocked by valid benchmark | Seat-balanced corrected tournament, tune and repeat |
| Android release | Automated build exists | Physical-device functional/performance QA |
| Online release | Automated Worker smoke exists | Two-device private/public match and recovery QA |
| Security/privacy | Partial | Auth lifecycle, rate limits, retention, deletion/export and review |

## 15. Implementation roadmap and exit criteria

### Phase A — Specification and product truth
- Keep this document, GDD, audit and README aligned.
- Map each acceptance criterion to source files and automated tests.
- Resolve conflicting/provisional rules before adding new feature scope.
**Exit:** no undocumented release-critical behavior; feature matrix has evidence links.

### Phase B — Rules, replay and AI quality
- Complete Dart/Worker parity and replay equivalence.
- Expand generated/property tests.
- Fix benchmark methodology and record seat/force/persona splits.
- Tune only measured AI/force issues and rerun identical benchmark.
**Exit:** no known parity defect; deterministic legal AI; balance report accepted with caveats.

### Phase C — NEXUS-first application UX
- Finish home, play, match, result, replay, Trials, profile and settings flows.
- Remove dead controls and legacy navigation ambiguity.
- Complete audio, motion, responsive and accessibility behavior.
**Exit:** every visible control has acceptance test; screen-flow QA passes.

### Phase D — Identity and social
- Complete guest recovery/linking, email/Google, profile sync, NEXUS friends/invites and safety controls.
**Exit:** account lifecycle and authorization tests pass; no progress loss on linking.

### Phase E — Competitive ecosystem
- Complete Ranked, rating, matchmaking fairness, seasons, Daily Anomaly and cosmetic rewards.
**Exit:** competitive exploit/abuse, load, balance and economy gates pass; ranked enabled intentionally.

### Phase F — Localization, security and release
- Complete all locales, Arabic RTL, accessibility, privacy/security and production operations.
- Run physical Android and two-device online QA using one identified candidate build.
**Exit:** all release gates signed off; only then label the product release-ready.

## 16. Change control and evidence

Every feature change must include:
- Spec section and acceptance criteria.
- Source implementation paths.
- Dart/Worker parity impact.
- Tests added or updated.
- Data migration/security impact.
- CI run and commit SHA.
- Remaining limitations.

Do not silently change numeric rules, score weights, force effects, match timing or ranked eligibility. Update the GDD and shared vectors first. Do not label a phase complete based solely on code presence or CI.

## 17. Confirmed repository constraints

- Preserve `MATCHMAKING` and `MATCH_ROOMS` Durable Object namespaces and IDs.
- Preserve production D1 and player/friend/history data; additive forward migrations only.
- Preserve Classic/Arena engines and replay compatibility until migration approval.
- Do not touch Pubget's `pubget-media` R2 bucket.
- Keep NEXUS server-authoritative.
- Do not perform production Worker deployment or real-account data mutation as part of documentation work.
