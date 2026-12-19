# X12O — Technology Evaluation and Approval Register
## STEP 03 · GDD v2.0 · Baseline-1

**Status:** Comparative assessment. Recommendations are not automatic approval. No paid service, account, deployment or cloud resource is created.

## 1. Summary

| Area | Candidate | Status |
|---|---|---|
| Engine/rendering | Unity 6 + URP | Direction specified by GDD; exact version to pin |
| Language | C# | Specified by GDD for shared simulation |
| Simulation | Portable deterministic C#, fixed 100ms step | Concept specified; arithmetic/order ADR required |
| Authority | Dedicated authoritative C# match host | Authority specified; runtime/hosting unresolved |
| Transport | WSS first, benchmark | Proposal |
| Matchmaking | Nakama or equivalent | GDD permits equivalent; selection pending |
| Identity/progression | Firebase Auth + Firestore + Cloud Functions, or equivalent | GDD candidate; approval pending |
| Recovery | 5-second snapshots + ordered journal | Snapshot interval specified; journal durability ADR required |
| CI/CD | GitHub Actions, isolated lanes | Proposal |
| Testing | Headless deterministic first, then Unity/device/network | Required approach |

## 2. Unity 6 and URP
**Recommendation:** retain Unity 6 + URP because GDD explicitly names it and the game is mobile-first Hybrid 3D. Benefits include mature mobile rendering, animation, camera, UI, profiling and iOS/Android export; C# also aligns with the shared simulation.

Alternatives: Unreal offers high-end rendering but likely increases mobile optimization and toolchain burden. Godot is lightweight/open but conflicts with the locked Unity direction and requires re-evaluating assets/tooling. A custom engine is out of scope.

Risks/costs: pin exact editor/package versions and review Unity licensing/CI terms before automation. URP does not guarantee performance: constrain draw calls, use shared soldier assets, LOD, pooled effects, texture budgets and quality tiers. Validate stable 30 FPS on a named 4GB device, not the editor.

**Approval:** engine family is already in GDD; pin exact Unity 6 release, URP package, iOS minimum and Android follow-on matrix via environment ADR.

## 3. C# and deterministic simulation
**Recommendation:** portable C# class library, separate from Unity assemblies. Unity-only MonoBehaviour rules are rejected because frame timing, scene lifecycle and physics couple authority to presentation. JavaScript Worker rules are rejected as primary rules engine because duplicated C#/JS rules can diverge and GDD calls for shared C#. Rust/C++ may be fast but add FFI/toolchain complexity and depart from the GDD without proven need.

Numeric candidates:
- Integer-scaled values: reproducible and easy to serialize, but fractional movement/modifiers require defined scales and rounding.
- Fixed-point: explicit fractional precision, but more implementation/test complexity and overflow risk.
- Floating point: familiar, but cross-platform exact determinism and replay are harder.

**Recommendation:** authoritative arithmetic should be integer-scaled or fixed-point; no scale, rounding or overflow policy is approved. Create golden vectors for terrain multipliers, damage caps, movement, production, capture timers and tie-breakers before freezing.

## 4. Authoritative server runtime and hosting
**Recommendation:** same portable C# simulation in a dedicated .NET LTS server process/container, with one authoritative match loop per match. Keep matchmaking and account APIs outside simulation.

Options:
- Current .NET LTS: natural C# fit, cross-platform, strong async I/O and diagnostics. Pin supported LTS version at implementation time; keep simulation independent of ASP.NET.
- Cloudflare Workers/Durable Objects: useful for edge coordination and current legacy services, but existing Worker is JavaScript and not a direct host for an ordinary .NET simulation process. Do not port rules to JS merely to reuse it.
- Unity headless server build: possible, but adds Unity runtime/build/licensing and risks presentation coupling. Prefer pure .NET unless a Unity-only dependency is proven.
- Nakama authoritative runtime: game backend features are attractive, but prove compatibility with the shared C# simulation, language/runtime constraints and deterministic loop before selecting.

Hosting:
- Managed container/app platform: simpler operations, but recurring cost and vendor lock-in.
- VPS: more control and potentially lower base cost, but patching, security, scaling and monitoring become your responsibility.
- Kubernetes: unnecessary operational burden for initial 1v1 MVP unless scale later justifies it.
- Local self-hosted: zero cloud spend for development and AI tests; not production hosting.

**Approval required:** runtime and hosting determine production cost and operations. Build a local proof-of-concept for two clients, 10Hz authority, reconnect, snapshots and load before provider selection. No paid resources are to be created.

## 5. Real-time transport
WSS/WebSocket has broad mobile support, bidirectional messaging and simple diagnostics, but TCP head-of-line behavior under loss. UDP/QUIC may reduce latency but adds reliability, security and protocol complexity. Managed networking SDKs accelerate room/relay/NAT traversal but add recurring cost and vendor dependency.

**Recommendation:** prototype WSS first. Two players, 10Hz simulation and modest entity count make it a reasonable baseline, not a guarantee. Sequence/deduplicate commands, compress deltas, filter visibility and support reconnect. Benchmark RTT, jitter, loss, bandwidth and server CPU before locking. Use UDP/QUIC only if measurements demand it.

## 6. Matchmaking and rooms
GDD says Nakama or equivalent.

| Option | Advantages | Costs / risks |
|---|---|---|
| Nakama | Game-oriented accounts, matchmaking, groups and authoritative match concepts | Hosting/operations; compatibility; possible duplicate identity/progression roles |
| Custom lightweight queue | Small 1v1 surface area and clear identity integration | Must build rating search, abuse controls, allocation, retries and monitoring |
| Firebase-only queue | Convenient identity integration | Not a purpose-built match authority; careful transactional queue design needed |

**Recommendation:** compare Nakama with a minimal custom queue after authority and identity boundaries are settled. Matchmaking never owns game rules. Approval pending.

## 7. Identity, progression and storage
GDD names Firebase Auth + Firestore + Cloud Functions or equivalent.

**Firebase candidate:** Auth for identity; Firestore for profile, owned cards, saved decks, rank/season, missions and cosmetics; Cloud Functions or trusted server API for match results/rewards. Benefits: integrated mobile SDKs and managed operations. Risks: usage-based cost, security-rule complexity, vendor coupling, transaction/data-model constraints and trust boundary design.

**Relational alternative:** PostgreSQL plus OIDC identity provider. Strong transactions and reporting, but more operations/integration and managed DB cost. Self-hosted SQL avoids vendor lock-in but increases backup, patching, security and availability burden; not recommended for a solo initial delivery.

**Recommendation:** Firebase is closest to the GDD and may reduce mobile integration, but do not provision until cost, data ownership, account deletion/export, security rules and migration are approved. Clients never write XP, ownership, rank or rewards directly. Match result verification and reward grants must be server-authorized and idempotent.

Match runtime storage is separate from account storage. Use snapshot blobs plus ordered journal records as a logical design; vendor and durability acknowledgement policy remain open.

## 8. CI/CD
Keep current Flutter/Worker workflows untouched. Add independent GitHub Actions lanes:
- Simulation: pinned .NET SDK, restore/build, unit/property/golden/replay tests, analyzers and coverage.
- Server: build, integration/protocol tests, container scan; staging deploy only after approval.
- Unity: pinned editor and package lock, batchmode compile, EditMode/PlayMode tests, asset validation and build artifact.
- iOS: macOS runner, pinned Xcode, protected signing secrets; no secrets in repository.
- Android: separate lane after iOS is stable, as GDD requires.
- Content: validate card IDs, schemas, effect types, localization, region graph and mirror symmetry.

Risks: macOS runner cost, Unity licensing, signing secret handling and flaky device tests. CI green is not proof of 4GB/30 FPS; local editor and device tests remain mandatory.

## 9. Testing strategy
1. Domain unit tests for every rule and GDD boundary.
2. Property tests: no negative resources, double spend, cap violations, duplicate IDs or invalid single-slot concurrency.
3. Golden deterministic tests: same seed + commands + content version produces identical hashes.
4. Scenarios: 4-minute protection, card gates at 2:00/4:00, 30:00 scoring, simultaneous defeat, core collapse/recovery, capture, starvation, terrain, reservations, cancellation, Spoils and reconnect.
5. AI self-play thousands of matches; validate GDD card win-rate target 45–55%, side A/B balance and point-finish target ≤20%.
6. Network fault tests: latency, jitter, packet loss, duplicate/reordered commands, reconnect, host restart and snapshot replay.
7. Unity UI/integration tests: landscape, camera levels, touch, status/rejection reasons and projection correctness.
8. Device performance: named 4GB reference phone, stable 30 FPS, memory/thermal profile, 40-squad cap and quality tiers.
9. Closed player test: average duration 15–25 minutes, tutorial completion ≥70%, usability and balance.
10. Release gates: iOS stable before Android; never release based only on editor/CI.

## 10. Approval register

| ADR | Decision | Recommendation | Why approval is required |
|---|---|---|---|
| ADR-001 | Server runtime/hosting | Portable C# simulation in .NET LTS match host | Production runtime, cost and operations |
| ADR-002 | Numeric determinism | Integer-scaled or fixed-point | Changes every authoritative calculation/replay |
| ADR-003 | Tick sub-order/tie-breaks | Canonical pipeline matching GDD §16 | Determines same-tick outcomes |
| ADR-004 | Transport | WSS prototype, benchmark alternatives | Latency/reliability/protocol impact |
| ADR-005 | Matchmaking | Nakama vs custom queue | Identity, room integration and recurring ops |
| ADR-006 | Account provider | Firebase candidate | Data ownership, security, cost and lock-in |
| ADR-007 | Journal durability | 5-second snapshots + durable ordered journal | Recovery guarantees and storage cost |
| ADR-008 | Toolchain/device matrix | Pin Unity, URP, .NET, Xcode and devices | Reproducibility and iOS-first delivery |
| ADR-009 | Slice content manifest | Exact 4 regions, 3 squads, 10 cards from GDD | Required before slice content implementation |

## 11. Next gates
Review architecture against GDD and close traceability gaps. Resolve ADR-001 through ADR-009; recommendations are not silently accepted. Resolve STEP 01 open questions only where architecture or vertical slice depends on them. Do not reopen locked gameplay values. No paid services until provider ADR approval. No Unity/gameplay code until architecture and implementation plan are approved.

## 12. References
- X12O GDD v2.0 (Baseline-1), especially §§3–6, 9–18, 20–27.
- game/implementation/MASTER_REQUIREMENTS.md
- game/implementation/OPEN_QUESTIONS.md
- game/X12O_V2_REPOSITORY_AUDIT.md
- game/implementation/TECHNICAL_RISKS.md
