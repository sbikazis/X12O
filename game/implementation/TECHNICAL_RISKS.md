# X12O v2.0 — Technical Risks Register (STEP 02)

**Scope:** Risks discovered from the actual repository state and the transition to GDD v2.0 Baseline-1. Severity is a planning assessment, not a probability guarantee.

## Severity scale

- **CRITICAL** — can invalidate architecture, correctness, security, or safe transition if ignored.
- **HIGH** — likely to cause major rework, schedule slip, data loss, or release failure.
- **MEDIUM** — manageable but requires explicit mitigation and acceptance.
- **LOW** — limited impact; monitor during implementation.

## Risk register

| ID | Severity | Risk | Evidence / cause | Impact | Mitigation / gate |
|---|---|---|---|---|---|
| RSK-001 | CRITICAL | Old NEXUS rules contaminate Baseline-1 implementation | Root README and code describe 12×12/hex turn-based games; new GDD is real-time 16-region empire strategy. | Wrong state model and expensive rewrite. | Separate project paths and namespaces; prohibit direct game-rule port; code review checks for legacy types/constants. |
| RSK-002 | CRITICAL | Authoritative server runtime is unresolved | GDD calls for deterministic shared C# simulation; current backend is JavaScript Worker/DO. | Two divergent rule implementations, insecure client authority, or incompatible hosting choice. | ADR must prove how the same C# simulation executes authoritatively before networking implementation. |
| RSK-003 | HIGH | No Unity project or Unity CI exists | No Assets/Packages/ProjectSettings/C# sources; workflows only test Flutter and Worker. | Cannot compile, test, or package Baseline-1. | Validate Unity editor/license/build-agent availability; create independent Unity and C# CI after environment decision. |
| RSK-004 | HIGH | Current CI can create false confidence | Latest Flutter run at HEAD was still in progress; it had only reached `flutter test`; Worker CI is path-filtered and was not observed on docs-only HEAD. | Legacy green status mistaken for new game readiness. | Label workflow scopes clearly; require separate simulation, Unity, server, and device gates. |
| RSK-005 | HIGH | Simulation determinism and cross-platform numeric consistency are not implemented | No C# simulation, canonical serializer, fixed-point policy, state hash, or Baseline-1 vectors. | Client/server divergence, replay mismatch, exploitable state. | Decide numeric representation, tick order, stable iteration, RNG policy, serialization and golden vectors before core systems. |
| RSK-006 | HIGH | Identity and progression architecture is undecided | Firebase Auth/Firestore/Cloud Functions and matchmaking are described in GDD/draft, but no Firebase config or integration exists. | Account duplication, unsafe rewards, migration complexity. | ADR for identity provider, trust boundaries, data ownership, identity bridge, and local/offline slice behavior. |
| RSK-007 | HIGH | Production legacy data and room namespaces could be damaged by migration | Worker uses deployed D1 and DO bindings; legacy and NEXUS routes coexist. | Existing users/matches/friends/replays could be lost or become unavailable. | Keep `worker/` untouched; additive migrations only for approved future services; backups and rollback tests before any production change. |
| RSK-008 | HIGH | Vertical-slice content is not yet selected | GDD defines slice scope (4 regions, 3 squads, 10 cards, AI, no network), but does not identify exact content IDs in the tracked requirements. | Blocked content implementation and acceptance scope drift. | Resolve OQ items for region/squad/card selection and lock a slice manifest before implementing content. |
| RSK-009 | HIGH | Performance target lacks a reproducible device test profile | GDD target is 4GB RAM / 30 FPS; repository has no Unity profiling data or device harness. | Late optimization and failure on target hardware. | Choose reference device, OS, resolution, scene workload, duration, thermal state and memory budget; add repeatable profiling gate. |
| RSK-010 | HIGH | Unity/iOS build path is absent | Existing CI builds Android APK from Flutter; GDD platform sequence starts with iOS then Android after stabilization. | Wrong release order and unavailable build tooling. | Confirm Apple build host/signing and Unity iOS export requirements; establish iOS-first pipeline separately. |
| RSK-011 | MEDIUM | Toolchain versions are not reproducibly pinned | Flutter stable is unpinned; package ranges use caret constraints; Wrangler uses a range; no lockfile appeared in inspected root/worker tree. | Builds may drift across dates or machines. | Pin Unity editor and package manifest versions; commit lockfiles where appropriate; pin SDK/action versions where feasible. |
| RSK-012 | MEDIUM | Branch divergence and lack of branch protection | Nine branches listed; all reported unprotected. Several are NEXUS audit/balance/fix branches. | Accidental merge of old rules or loss of current work. | Keep main protected before code scale-up; classify/close stale branches after review; use feature branches for new isolated components. |
| RSK-013 | MEDIUM | Large legacy documentation set can mislead future contributors | README and many docs identify NEXUS as current product; Baseline-1 docs coexist with historical specs. | Wrong source of truth and requirements drift. | Add a clear documentation index and historical labels in a separate documentation task; GDD v2.0 remains sole design authority. |
| RSK-014 | MEDIUM | Existing tests do not cover Baseline-1 requirements | 29 Dart tests and 3 Worker tests target old products; no C# or Unity tests. | No regression protection for new systems. | Build test IDs from MASTER_REQUIREMENTS and write new simulation tests before presentation integration. |
| RSK-015 | MEDIUM | Existing replay/event model is not suitable as a direct contract | NEXUS event schema stores turn actions, revisions, timestamps and NEXUS state; Baseline-1 is a 10Hz simulation. | Event volume, incompatible replay, storage and recovery issues. | Design a new event/snapshot policy with deterministic tick sequencing and bounded storage. |
| RSK-016 | MEDIUM | Original GDD source is not present in repository tree | The inspected tree has extracted requirement docs but no original PDF file. | Future audits may rely on derived documents rather than authoritative pages. | Decide canonical PDF storage, checksum/versioning, and access; never replace the source with summaries. |
| RSK-017 | MEDIUM | Asset pipeline and licensing are not established | No Unity asset pipeline or new Hybrid 3D asset manifests exist. | Rework, memory/performance problems, or licensing issues. | Define temporary-slice asset policy, import settings, source/license manifest, and final-art gate. |
| RSK-018 | LOW | Legacy root naming/description conflicts with new product identity | Repository description and README still market THE NEXUS. | Contributor confusion and incorrect assumptions. | Update top-level navigation only after agreeing a dual-product/legacy banner; do not delete legacy docs. |

## Immediate blockers before Baseline-1 code

1. **Architecture blocker:** approve the C# authoritative simulation runtime and hosting design.
2. **Project blocker:** validate Unity 6 editor, URP compatibility, build environment, and iOS-first pipeline.
3. **Scope blocker:** lock the vertical-slice content manifest (four regions, three squad types, ten cards).
4. **Determinism blocker:** specify numeric representation, tick/event order, serialization, snapshot/replay and state hash.
5. **Operations blocker:** establish identity, progression, match persistence, deployment, and rollback boundaries.
6. **Quality blocker:** define the actual 4GB/30FPS reference-device benchmark.

## Explicit non-actions in STEP 02

- No old source file was edited, moved, renamed, or deleted.
- No Worker deployment, D1 migration, Durable Object change, or production request was made.
- No NEXUS rules or database schema were ported.
- No Unity/C# game code was created.
- The technical plan remains a proposal; this risk register does not approve .NET, Nakama, Firebase, or a Cloudflare role for the new game.
