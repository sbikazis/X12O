# X12O v2.0 — Repository Audit (STEP 02)

- **Audit date:** 2026-12-19
- **Repository:** `sbikazis/X12O`
- **Default branch:** `main`
- **Inspected HEAD:** `16b6c0f48527d6694a37d2f65b06b638c131cf2c`
- **HEAD commit:** `docs(x12o): assign stable IDs to all 60 card entries`
- **Design authority:** `X12O — الوثيقة الرئيسية النهائية v2.0 (Baseline-1)`.
- **Audit status:** Repository metadata, complete recursive Git tree, selected source/configuration files, test inventory, and Actions run metadata inspected. No repository files outside this audit were modified. No local build/test command was executed in this audit.

## 1. Executive finding

The repository is **not yet an implementation of X12O v2.0 Baseline-1**. It is an existing Flutter/Dart product implementing the older 12×12 Classic/Arena and THE NEXUS turn-based hex strategy game, with a JavaScript Cloudflare Worker backend.

The approved Baseline-1 is a different product architecture and simulation: Unity 6 + URP, real-time 1v1 empire strategy, 16 regions, seven terrains, five resources, buildings, military squads, 60 cards, and a deterministic simulation at 10 updates per second with an authoritative server.

**Decision:** preserve the current Flutter/Dart and Worker implementation as a legacy product. Do not port its game rules, state model, UI, card/ability model, protocol payloads, or database match schema into Baseline-1. Create the new Unity/simulation implementation in isolated paths only after the architecture decisions are approved.

## 2. Repository state and source inventory

### 2.1 Repository metadata

- Public repository; default branch `main`.
- The inspected recursive Git tree contains **144 entries** and was not truncated.
- The root contains `.github/`, `android/`, `game/`, `lib/`, `test/`, `worker/`, `README.md`, `pubspec.yaml`, and `analysis_options.yaml`.
- No `Assets/`, `Packages/manifest.json`, `ProjectSettings/`, Unity project, C# source, .NET solution, or Unity build workflow exists in the inspected tree.
- No iOS project directory is present in the inspected tree.
- No Firebase configuration or Nakama server configuration is present in the inspected tree.

### 2.2 Branches

Nine branches were returned by the repository branch listing:

| Branch | Tip SHA (short) | Purpose inferred from branch name |
|---|---|---|
| `main` | `16b6c0f` | Current default branch |
| `audit/nexus-power-edge-parity` | `c809ed3` | NEXUS parity audit |
| `balance/architect-warden-seat-audit` | `9c5cdfd` | NEXUS balance |
| `balance/persona-stability-dec11` | `6cccfdb` | NEXUS AI persona stability |
| `balance/warden-nova-retune` | `97a15d9` | NEXUS balance tuning |
| `feature/flutter-mvp-foundation` | `d770761` | Flutter MVP |
| `fix/nexus-ai-nova-chronos-compat` | `a21131e` | NEXUS AI compatibility |
| `fix/nexus-ai-search-symmetry` | `0cd1152` | NEXUS AI symmetry |
| `test/nexus-formation-parity-vectors` | `a5172b1` | NEXUS parity tests |

All nine branches were reported as unprotected. Branch names are descriptive only; no branch was merged, deleted, or modified during this audit. Before future development, stale branches should be reviewed against `main`; do not merge them into the new game merely because they contain tests or fixes.

### 2.3 Recent history

The latest commits on `main` are STEP 01 documentation commits on 2026-12-19:

- `16b6c0f` — stable IDs for all 60 card entries.
- `f81eba8` — Baseline-1 open questions.
- `98ea4e1` — requirements traceability.
- `7d7c332` — corrected requirements inventory count.
- `f126767` — master requirements extraction.
- `a7fd78f` — implementation documentation directory.
- `c0a33e0` — technical architecture draft.
- `aa6a0fd` — previous repository audit.

This confirms that the latest changes are documentation-only; no new Unity or simulation code has appeared in these commits.

## 3. Existing application and dependency stack

### 3.1 Flutter application

- Entry points: `lib/main.dart`, `lib/app.dart`.
- 53 Dart source files under `lib/` were present in the recursive tree.
- The UI includes Classic/Arena and NEXUS screens, lobby/match screens, replay/trials/tutorial, onboarding, profiles, friends, accessibility settings, and localization.
- `pubspec.yaml` declares Dart SDK range `>=3.3.0 <4.0.0`; the CI installs Flutter's `stable` channel without pinning an exact Flutter/Dart version.
- Direct packages: `country_picker ^2.0.28`, `crop_your_image ^2.0.1`, `shared_preferences ^2.5.3`, `image_picker ^1.1.2`, `path_provider ^2.1.5`, `http ^1.5.0`, `web_socket_channel ^3.0.3`; dev packages `flutter_test` and `flutter_lints ^4.0.0`.
- The Android directory contains an Android app scaffold. There is no Unity mobile build pipeline.

**Assessment:** Flutter widgets, navigation, and screen implementations are bound to the old game and are not a client foundation for the Unity product. Some product UX concepts (onboarding, accessibility, localization, profile/friends) may be used as requirements references, but must be redesigned and reimplemented against Baseline-1 and its platform requirements.

### 3.2 Legacy and NEXUS game engines

The Dart game layer includes Classic/Arena engines and NEXUS modules such as:

- `lib/game/nexus/nexus_engine.dart`, `nexus_state.dart`, `nexus_abilities.dart`, `nexus_ai.dart`, `nexus_clock.dart`, `nexus_objectives.dart`, `nexus_replay_engine.dart`.
- Other old game modules include `arena_engine.dart`, `game_engine.dart`, `game_state.dart`, and opponent/training analysis code.

The NEXUS rules model a radius-3 axial hex board with 37 legal cells, seven Relays, two Anchors, connected nodes, alternating turns, Action Points, Energy, selected cosmic forces, and round/clock adjudication. This is structurally and semantically different from Baseline-1's real-time regional empire simulation.

**Assessment:** retain these engines as legacy code and historical reference only. Do not reuse their gameplay logic, entity model, state transitions, AI strategy, or numerical rules.

## 4. Cloudflare backend

### 4.1 Runtime and configuration

- Worker entry point: `worker/src/index.js`.
- ES module JavaScript; `worker/package.json` declares Node test runner, Wrangler `^4.48.0`, and `ws ^8.18.3`.
- Worker CI uses Node.js 22.
- Wrangler compatibility date: `2026-11-28`.
- Durable Object bindings/classes: `MatchRoom`, `MatchmakingQueue`, and `NexusRoom`; SQLite-backed Durable Object storage is configured.
- D1 binding: `X12O_DB`, database name `x12o-production`, with migrations in `worker/migrations/`.
- Four SQL migrations exist: initial player/match schema, friend challenges, NEXUS match history, and NEXUS replay events.

### 4.2 Protocols and data

- Legacy `/v1/*` routes preserve the old 12×12 Classic/Arena model.
- NEXUS uses a separate `/v2/nexus/*` route family and `NexusRoom` Durable Object.
- NEXUS protocol uses authenticated room credentials, command envelopes, state revisions, server-side validation, clocks, reconnect grace, event history, and participant-authorized replay.
- The Worker has a separate JavaScript implementation of NEXUS rules in `worker/src/nexus_rules.js` and clock logic in `worker/src/nexus_clock.js`.
- D1 schemas include player credentials, profiles, old match records, friendships, achievements/seasons, NEXUS match history, and ordered replay events.

**Assessment:** the backend demonstrates useful infrastructure patterns, but it is not a Baseline-1 backend. Its NEXUS command payloads, board state, turn clocks, result semantics, and database schemas must not become the new game's contract. Do not change production Durable Object namespaces, D1 data, or v1/v2 routes as part of the new game build.

## 5. Tests and CI/CD evidence

### 5.1 Test inventory

- **29 Dart test files** under `test/`, covering Classic/Arena, NEXUS engine/abilities/AI/adjudication/clock, client/server parity vectors, replay, UI journey/navigation/accessibility, profiles, localization, and online clients.
- **3 Worker Node test files** under `worker/test/`, covering old rules, NEXUS rules, and NEXUS clock behavior.
- The parity fixtures validate agreement between the existing Dart and JavaScript NEXUS implementations. They do not validate Baseline-1.

### 5.2 Workflows

Two active workflow definitions exist:

1. `.github/workflows/flutter-ci.yml`
   - Runs on pushes and PRs targeting `main`.
   - Generates an Android scaffold, runs `flutter pub get`, `flutter analyze`, `flutter test`, builds a release APK, and uploads it as an artifact.
   - Uses Flutter stable without an exact version pin.
2. `.github/workflows/worker-ci.yml`
   - Runs when `worker/**` or the Worker workflow changes on `main`.
   - Uses Node 22, installs Worker tooling, runs `npm test`, runs Wrangler deploy dry-run, applies D1 migrations locally, and smoke-tests Worker/DO routes and room flows.

### 5.3 Observed run state at audit time

- Latest `main` HEAD: `16b6c0f...`.
- Flutter CI run **#1108**, run ID `50502508668`, was **in progress** at inspection. Checkout, Flutter setup, Android scaffold generation, dependency resolution, and `flutter analyze` had passed; `flutter test` was still running; APK build and artifact upload were pending.
- Previous Flutter run for `c0a33e0...` completed successfully, but it is not the current HEAD.
- The recent STEP 01 commits changed only documentation and do not match the Worker workflow's `worker/**` path filter. A Worker CI run for current HEAD was therefore not observed.
- No Unity CI, Unity editor compile, Play Mode test, iOS build, device profiling, or Baseline-1 multiplayer test exists in the current pipeline.

**Important:** even a successful Flutter or Worker workflow only verifies the old products and their documentation changes. It does not establish readiness of the new Unity game.

## 6. Documentation state

The repository contains extensive NEXUS-era documents, including the old master specification, NEXUS GDD, source traceability, feature completion matrix, UI acceptance, implementation audit, and Worker protocol documentation. These remain useful for understanding the old implementation only.

Baseline-1 preparation documents now include:

- `game/X12O_V2_BASELINE_ADOPTION_AND_MIGRATION_PLAN.md`
- `game/X12O_V2_REPOSITORY_AUDIT.md`
- `game/X12O_V2_TECHNICAL_PLAN_DRAFT.md`
- `game/implementation/MASTER_REQUIREMENTS.md`
- `game/implementation/REQUIREMENTS_TRACEABILITY.md`
- `game/implementation/OPEN_QUESTIONS.md`

The technical plan is still explicitly a **draft**. It proposes a separate Unity project, pure C# simulation, a .NET authoritative server, and a possible supporting matchmaking service. These are proposals, not approved architecture decisions. The original GDD PDF was not found in the repository tree inspected here; retain the user's original PDF as the authoritative source and decide separately whether to add a controlled copy to the repository.

## 7. Reuse / rebuild / isolate summary

| Component | Classification | Rule |
|---|---|---|
| Flutter/Dart UI and screens | ISOLATE / REBUILD | Preserve old app; new game UI is Unity-native. |
| Classic/Arena/NEXUS engines | ISOLATE | No game-rule or state-model port. |
| NEXUS AI | ISOLATE | Rebuild AI for Baseline-1; only generic test methodology may inform it. |
| Localization/accessibility UX | REFERENCE | Re-specify and reimplement; do not transplant Flutter widgets. |
| Cloudflare Worker/DO/D1 | ISOLATE; selective infrastructure reuse only after ADR | Preserve production namespaces, data and routes. |
| Authoritative command validation concepts | REFERENCE / REIMPLEMENT | Design new commands and rules from Baseline-1. |
| Ordered event/replay concepts | REFERENCE / REIMPLEMENT | New event schema and versioning required. |
| Existing CI workflows | KEEP | Continue protecting legacy product; add independent Unity/.NET pipelines later. |
| Dart/Node test patterns and parity fixtures | REFERENCE | Create new C# tests and Baseline-1 fixtures. |
| NEXUS D1 schemas and match records | DO NOT REUSE AS NEW GAME SCHEMA | New data model and persistence decisions required. |
| NEXUS artwork and UI board | ISOLATE | No assumption of compatibility with Hybrid 3D world. |

## 8. Isolation recommendation

1. Keep root Flutter files and `worker/` unchanged while the legacy app remains supported.
2. Place the Unity client in a separate project root, proposed as `unity/X12O/`.
3. Place the deterministic C# simulation in a separate non-Unity project, proposed as `simulation/`, so it can be tested headlessly and shared with the authoritative server.
4. Place the authoritative server in a separate project path only after its runtime/hosting decision is approved.
5. Use distinct CI workflows and path filters for Unity, simulation, and server; do not alter the semantics of the existing Flutter/Worker pipelines.
6. Keep Baseline-1 requirements, ADRs, test vectors, and build instructions under `game/` or other explicitly approved documentation paths.
7. Do not move the old app to an archive folder yet. Any later archival or root restructuring requires a separate migration plan and explicit approval.

## 9. High-priority decisions before new implementation

- Select and validate the authoritative C# server runtime and hosting approach.
- Decide whether Cloudflare remains only for existing NEXUS/legacy services or is used for any new supporting services.
- Decide the identity bridge and account/progression boundary for Firebase and any matchmaking provider.
- Define deterministic numeric representation, serialization, event ordering, snapshots, and recovery for the new simulation.
- Confirm Unity editor version, render pipeline package versions, target iOS/Android minimums, and build agents.
- Resolve vertical-slice content selection (4 regions, 3 squad types, 10 cards) before locking slice content.
- Define device/performance test hardware and acceptance procedure for 4GB RAM / 30 FPS.
- Establish ownership and storage location of the original GDD PDF.

## 10. Audit limitations

- This was a remote GitHub source/configuration audit. No repository clone, local Flutter/Dart/Node build, live Cloudflare production mutation, Unity Editor, or physical device was used.
- The latest Flutter run was still in progress at the time its job steps were inspected; no final conclusion is claimed for that run.
- Worker CI is configured, but its current-HEAD execution was not established.
- No production secrets or protected environment settings were inspected.
