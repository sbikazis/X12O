# X12O v2.0 — Repository Audit

- **Audit date:** 2026-12-19
- **Repository:** `sbikazis/X12O`
- **Branch inspected:** `main`
- **Inspected HEAD:** `e372785c376d7bf0766e48583574b2e4a9104d55`
- **Design authority:** `X12O — الوثيقة الرئيسية النهائية v2.0 (Baseline-1)`, 21 pages.
- **Audit status:** Initial repository and architecture inventory complete; runtime execution and device testing not performed.

## 1. Executive finding

The repository is a functioning Flutter/Dart implementation of the earlier **X12O — THE NEXUS** product, not an implementation of the approved GDD v2.0 Baseline-1.

The approved Baseline-1 describes a real-time 1v1 empire strategy game built with Unity 6 and URP, a 16-region map, resource economy, buildings, military squads, card systems, and a deterministic fixed-step simulation. The inspected repository instead contains a Flutter application, Dart turn-based game engines, and a JavaScript Cloudflare Worker for the legacy and NEXUS protocols.

**Conclusion:** do not treat the existing game engine or NEXUS rules as a starting implementation of Baseline-1. Preserve the existing project and selectively reuse generic product infrastructure only after review.

## 2. Repository inventory

The recursive Git tree contains 137 entries. The root contains:

- `lib/`: Flutter/Dart application and game logic.
- `test/`: Dart unit, integration-style, UI, and parity tests.
- `worker/`: Cloudflare Worker, Durable Objects, D1 migrations, and Node tests.
- `.github/workflows/`: Flutter and Worker CI workflows.
- `game/`: NEXUS specifications, audits, traceability documents, and the v2.0 adoption/BAL documents.

No Unity project structure was found in the inspected tree: no `Assets/`, `Packages/manifest.json`, `ProjectSettings/`, or C# source files. No Unity build pipeline was found.

## 3. Existing client and game code

The current client entry point is Flutter (`lib/main.dart`, `lib/app.dart`). The application includes screens, localization, accessibility preferences, profiles, onboarding, training, and online flows.

The game logic includes:

- Original Classic/Arena Dart engines.
- NEXUS Dart engine, state, abilities, clock/adjudication, AI, and replay systems.
- A NEXUS online client using HTTP and WebSockets.

The NEXUS engine is based on a hex-node network, alternating turns, action points, energy, cosmic forces, and relay/anchor objectives. Those rules do not match Baseline-1's real-time regional empire simulation.

### Reuse classification

| Existing area | Assessment for Baseline-1 |
|---|---|
| NEXUS and Classic/Arena rule engines | **Do not port as game rules.** Different game model and state transitions. Keep archived. |
| Flutter screens and board widgets | **Do not reuse as the Unity game client.** They are tied to the old UI and board model. |
| Localization and accessibility concepts | **Potential reference only.** Reimplement against the new UI and target platforms. |
| Profile, friends, onboarding, and account flows | **Potentially reusable product requirements/patterns**, subject to authentication and data-model redesign. |
| Replay/event history concepts | **Potentially reusable architecture ideas**, not the old NEXUS event schema or match rules. |
| Existing automated test patterns | **Reusable testing approach only.** New tests must be written for Baseline-1. |

## 4. Existing backend and infrastructure

The current backend is a JavaScript Cloudflare Worker with Durable Objects and D1.

Observed components include:

- Legacy v1 routes and match-room infrastructure.
- A separate NEXUS v2 protocol and `NexusRoom` Durable Object.
- WebSocket room connections, matchmaking, reconnect handling, authoritative turn/action validation, and replay-event persistence.
- D1 migrations for player profiles, credentials, matches, friendships, and NEXUS match history.

The NEXUS backend rules are JavaScript and implement the old turn-based hex game. They are not the C# deterministic simulation specified by Baseline-1.

Baseline-1 instead names Unity 6/URP, a deterministic C# fixed-step simulation at 10 updates per second, an authoritative server, Firebase Auth/Firestore/Cloud Functions for accounts and progression, and Nakama or an equivalent for matchmaking/rooms.

### Backend reuse classification

- **Reusable concepts:** authoritative command processing, ordered events, reconnect/snapshot patterns, room lifecycle, server-side validation, and test harness ideas.
- **Not reusable as-is:** NEXUS rules, turn/energy/action-point state, old protocol payloads, old match result schema, and current D1/NEXUS persistence model.
- **Architecture gap:** the current JavaScript Worker is not the C# simulation runtime described by the new GDD. A deliberate server-runtime decision is required before implementation.

## 5. Build and quality automation

The repository has two GitHub Actions workflows:

1. Flutter CI: generates Android scaffold, runs `flutter pub get`, `flutter analyze`, `flutter test`, and builds a release APK.
2. Worker CI: installs Node tooling, runs Worker tests, performs a Wrangler dry-run bundle, and executes local Durable Objects/D1 smoke tests.

The most recent observed workflow run for the inspected HEAD was Flutter CI and completed successfully. This confirms the existing Flutter project pipeline, **not** the correctness or readiness of the new Unity game. The Worker workflow is configured and active; a recent run result was not verified in this audit.

No local Unity compilation, Unity play-mode test, mobile-device performance test, or two-player Baseline-1 network test was run.

## 6. Baseline-1 implementation gaps

The repository currently lacks the implementation foundation for these approved systems:

- Unity 6 / URP project and mobile scene pipeline.
- 16-region world/map and terrain model.
- Five-resource economy and production/consumption simulation.
- Building construction, upgrades, damage, disablement, capture, repair, and queues.
- Military squad data and movement/combat simulation.
- Real-time territory control and capital/Core victory conditions.
- The 60-card data set and card effect runtime.
- Deterministic C# fixed-step simulation and reproducible state snapshots.
- Baseline-1 AI opponent and self-play simulation.
- New landscape game HUD, map interaction, card collection/deck UI, tutorial, and result screens.
- Server runtime and protocol for authoritative real-time simulation.

## 7. Risks and decisions to resolve in the technical plan

1. **Authoritative C# runtime:** choose where the shared deterministic C# simulation runs on the server. The chosen runtime must support the required fixed-step execution, ordered commands, snapshots, reconnect, and anti-cheat validation.
2. **Nakama integration:** verify the selected Nakama hosting/runtime model against the C# simulation requirement, rather than assuming the current Cloudflare Worker can host it.
3. **Account and progression boundaries:** define the exact responsibilities of Firebase Auth, Firestore, Cloud Functions, matchmaking, and the authoritative match server.
4. **Simulation parity:** define how client prediction/interpolation and server authority avoid divergent results.
5. **Platform scope:** the GDD lists iOS first and Android after stabilization; the CI currently builds Android only. Confirm the platform release sequence and add the matching Unity build/QA pipeline.
6. **Asset pipeline:** the GDD requires original Hybrid 3D assets and a 4GB RAM / 30 FPS target. Asset production and performance validation must be planned separately from gameplay code.
7. **GDD validation:** numerical values are locked in Baseline-1. Any balance change must follow the BAL process and be based on simulation or playtest evidence.

## 8. Recommended migration strategy

- Preserve the existing Flutter/NEXUS implementation on `main`; do not delete or overwrite it.
- Create a clearly isolated Unity 6 project area for Baseline-1 after the technical plan is approved.
- Keep the approved PDF and BAL governance as the design source of truth.
- Build the economy/combat simulation before final 3D art, as required by the GDD roadmap.
- Introduce the 4-region / 3-squad / 10-card vertical slice before expanding to the full 16-region / 60-card scope.
- Reuse only reviewed infrastructure concepts; do not import NEXUS gameplay logic into Baseline-1.

## 9. Audit boundary

This is a source/tree/configuration audit, not a complete code-quality review. No repository files were deleted or modified by this audit, no Unity code was added, and no runtime test was claimed. The next deliverable is a detailed Baseline-1 technical architecture and implementation plan with explicit proposed decisions and acceptance gates.
