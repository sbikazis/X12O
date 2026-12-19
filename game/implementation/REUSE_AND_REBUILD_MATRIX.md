# X12O v2.0 — Reuse and Rebuild Matrix (STEP 02)

**Authority:** X12O GDD v2.0 · Baseline-1. This matrix classifies existing repository assets; it does not approve any new runtime, vendor, protocol, or gameplay rule.

## Classification key

- **REUSE** — safe to retain/use directly with no change to its meaning.
- **REFERENCE / REIMPLEMENT** — useful design or engineering pattern, but implement a new Baseline-1 version.
- **ISOLATE** — preserve for the old product; do not connect it to the new game's runtime.
- **REBUILD** — new implementation required.
- **DO NOT PORT** — old gameplay rules/data contracts are incompatible.

## Matrix

| Existing asset | Classification | What can be carried forward | What must not be carried forward / required action |
|---|---|---|---|
| Root Flutter application (`lib/`, `android/`, `pubspec.yaml`) | ISOLATE | Keep building and testing the legacy app during transition. | Do not turn it into the Unity game client or mix Unity gameplay state into Flutter. |
| Flutter navigation, screens, board widgets | ISOLATE / REBUILD | UX observations and usability lessons may be recorded. | Old screens and 2D board are bound to Classic/NEXUS interaction and must not be transplanted as Baseline-1 UI. |
| Accessibility preferences and localization | REFERENCE / REIMPLEMENT | Accessibility checklist, localization workflow, locale coverage lessons. | Rebuild presentation and input behavior in Unity; revalidate landscape, safe areas, touch interaction, and RTL from Baseline-1 requirements. |
| Player profile, onboarding, friends, local preferences | REFERENCE / REIMPLEMENT | Product concepts and user journey requirements. | Do not assume old identity, player token, profile, friend, or persistence schema is the new account contract. |
| Classic/Arena Dart engines | ISOLATE / DO NOT PORT | Historical behavior only if comparing old releases. | Board, scoring, turns, abilities, and old game state are not Baseline-1 rules. |
| NEXUS Dart engine/state/abilities/objectives/clock | ISOLATE / DO NOT PORT | General lesson: separate state transitions and rule validation from widgets. | No hex network, Relay/Anchor objectives, AP/Energy, alternating turns, cosmic forces, NEXUS cooldowns, or round adjudication may enter the new game unless independently specified by Baseline-1 (they are not). |
| NEXUS AI and strategy analysis | ISOLATE / REBUILD | AI test harness structure, deterministic scenario evaluation, symmetry/property-testing ideas. | Rebuild decision policy around regions, resources, buildings, squads, cards, and real-time priorities. |
| NEXUS replay engine and fixtures | REFERENCE / REIMPLEMENT | Ordered event playback, reproducible fixtures, regression-test patterns. | New event names, payloads, state hashes, snapshots, and replay rules must be designed from Baseline-1. |
| Dart/Worker parity vectors | REFERENCE / REIMPLEMENT | Cross-runtime fixture-driven parity as a testing technique. | Do not reuse NEXUS fixture contents as expected X12O v2 outcomes. |
| Flutter HTTP/WebSocket clients | REFERENCE / REIMPLEMENT | Connection lifecycle, retry UX, and message transport lessons. | New protocol, authentication, sequencing, interpolation, reconnect and authoritative state are new contracts. |
| Cloudflare Worker project (`worker/`) | ISOLATE initially | Keep deployed legacy/NEXUS services operating without disruption. | Do not replace the existing entry point or routes with Baseline-1 match simulation. |
| Durable Object room lifecycle | REFERENCE / conditional reuse | Single-room ownership, serialized coordination, alarms, and connection lifecycle patterns can inform a fresh design. | Do not reuse current room state or assume old namespaces are compatible with real-time regional simulation. Any direct reuse requires ADR and compatibility proof. |
| Worker command validation | REFERENCE / REIMPLEMENT | Validate on server; reject stale revisions and unauthorized commands; commit only valid state transitions. | Reimplement all command legality from Baseline-1. Old NEXUS board bounds, AP, Energy, seat/turn checks and action types are prohibited. |
| Durable Object snapshots and reconnect | REFERENCE / REIMPLEMENT | Persistence/recovery concepts and failure-case tests. | New 10Hz simulation, 5-second snapshots, replay boundary, recovery and reconnect semantics must be designed for Baseline-1. |
| D1 player/friend/profile data | ISOLATE | Preserve existing player records and deployed database. | Do not treat it as the new account/progression schema. Do not run destructive migrations. |
| D1 old match and NEXUS history/replay schema | DO NOT PORT | Historical records stay readable for the old product. | New match result/event model requires its own schema and migration strategy. |
| Wrangler configuration and Cloudflare deployment scripts | ISOLATE / REFERENCE | Operational knowledge and deployment checklist. | Do not assume current bindings, production database, or namespaces are approved for Baseline-1. |
| Existing GitHub Actions Flutter CI | REUSE for legacy | Continue to protect Flutter code. | It is not a Unity build/test workflow and must not be renamed or repurposed as one. |
| Existing Worker CI | REUSE for legacy | Continue testing old Worker behavior and local DO/D1 smoke flows. | It does not test the new C# simulation or Unity client. |
| Existing Dart and Node test suites | REFERENCE | Test organization, fixtures, edge-case coverage, and deterministic test patterns. | New tests must assert Baseline-1 requirements and run against new code. |
| Existing NEXUS technical/GDD documents | ISOLATE / HISTORICAL | Use only to understand the old implementation and migration history. | Never use them to resolve a Baseline-1 ambiguity or override GDD v2.0. |
| Existing Baseline-1 audit and technical-plan draft | UPDATE / PROPOSAL | Audit is updated by STEP 02; technical plan remains a draft for ADR review. | Draft architecture choices are not approved solely by being documented. |

## Safe reuse principles

1. Reuse **engineering patterns**, not the old game's behavior.
2. Any code candidate must pass a clean-room review: no imports or references to NEXUS rule types, constants, serialized states, or protocol DTOs.
3. Keep legacy and new game CI pipelines independent.
4. Keep production Worker, Durable Object namespaces, D1 records, and deployed routes unchanged.
5. Build Baseline-1 simulation tests directly from requirement IDs and GDD source references.
6. Reuse of a vendor/service or code module requires an ADR documenting compatibility, security, operational cost, and migration/rollback.

## Recommended repository boundary (proposal; no folders created by STEP 02)

```text
/
├── game/                 # Baseline-1 GDD-derived requirements, audits, ADRs
├── lib/                  # existing Flutter legacy client — preserve
├── android/              # existing Flutter Android scaffold — preserve
├── test/                 # existing Dart legacy tests — preserve
├── worker/               # existing legacy/NEXUS Cloudflare backend — preserve
├── unity/X12O/            # proposed new Unity 6 client
├── simulation/            # proposed pure C# deterministic simulation
└── server/                # proposed authoritative server; runtime TBD
```

The proposed paths are boundaries for future work, not a decision to implement the server in .NET or to select a hosting provider.
