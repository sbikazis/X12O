# X12O — Project Boundaries and Isolation Rules
## STEP 04 · GDD v2.0 · Baseline-1

**Status: PROPOSAL ONLY.** No project moves, imports, references, build changes or service changes are performed.

## 1. Repository-level separation

The repository currently contains a Flutter application and Cloudflare Worker built around the older NEXUS game. X12O v2.0 is a separate product implementation with different rules, engine and runtime. Keep both at their current paths.

~~~mermaid
flowchart TB
  subgraph Repo["sbikazis/X12O"]
    subgraph Legacy["Existing legacy product — frozen boundary"]
      FL["Flutter app: lib / android / ios / test"]
      WR["Cloudflare Worker: worker"]
      DB["D1 migrations and Durable Objects"]
      FL <--> WR
      WR <--> DB
    end
    subgraph New["New X12O v2.0 — proposed roots"]
      UNI["Unity presentation"]
      SIM["Portable C# simulation"]
      SRV["Authoritative match server"]
      CON["Versioned contracts"]
      DATA["Game content"]
      UNI --> CON
      UNI --> SIM
      SRV --> CON
      SRV --> SIM
      SIM --> DATA
      AI["AI"] --> SIM
    end
    DOC["game/ documentation and ADRs"]
  end
~~~

The diagram expresses logical dependencies, not a decision to share a compiled binary or to deploy the server.

## 2. Hard boundaries

### Legacy Flutter/NEXUS
- Remains at root paths already used by Flutter.
- Retain its package manifest, lockfile, source, tests, Android/iOS scaffolding and workflows.
- No renaming to `legacy/`, no relocation, no broad formatting, dependency upgrade or cleanup as part of X12O structure work.
- No new X12O rules inside Flutter widgets or legacy app state.
- No import of old NEXUS game rules into X12O simulation.

### Existing Cloudflare Worker and data
- Retain `worker/`, Wrangler config, D1 migrations, Durable Object classes/bindings and `worker-ci.yml` in place.
- Do not reuse NEXUS match endpoints, state schemas, D1 tables or DO storage for X12O.
- No production deployment, migration, binding edit, namespace change or data deletion.
- A future edge gateway integration would require a separate ADR, security review and explicit approval.

### New Unity project
- Root only at `unity/X12O/`.
- Contains scenes, prefabs, materials, textures, animation, audio, UI, camera, input and presentation adapters.
- Scripts in Unity may translate player intent into commands and render projections/events.
- No authoritative economy, combat, capture, card eligibility, damage, cooldown, victory or reward logic in MonoBehaviours.
- No references to Flutter source or Worker modules.

### Portable simulation
- Root only at `simulation/`.
- Pure C# domain: deterministic match state, rules, map graph, economy, buildings, squads, combat, cards, empire and victory.
- No UnityEngine, MonoBehaviour, GameObject, Transform, physics scene, rendering, audio, UI, socket, cloud SDK, database driver or wall-clock dependency.
- The simulation owns gameplay legality and deterministic state transitions.
- Headless tests run without Unity Editor or network services.

### Match server
- Root only at `server/`, conditional on ADR-001.
- Owns authenticated match lifecycle, sequencing, authoritative tick scheduling, replication, recovery and final result submission.
- References simulation and protocol contracts; does not reimplement game rules.
- Account and matchmaking provider adapters remain outside the simulation assembly.
- No client is allowed to host or declare an authoritative ranked result.

### Contracts and content
- `contracts/` stores versioned wire schemas and compatibility fixtures, not a second copy of domain rules.
- `content/` stores validated data definitions; effect execution remains in typed simulation handlers.
- Content is pinned by version/hash at match creation; a running match never silently hot-loads changed definitions.
- Schema changes require compatibility tests and version increments.

## 3. Dependency rules

Allowed logical dependencies:
- Unity Presentation → Client Adapter → Simulation API for offline/local slice; online outcomes are received from the authoritative server.
- Unity Client ↔ versioned Protocol Contracts.
- Match Server → Simulation API + Protocol Contracts + storage/identity ports.
- Simulation → Content definitions + deterministic primitives.
- AI → observation and command interfaces exposed by Simulation.
- Tools/CI → validators and public interfaces of the projects they test.

Forbidden dependencies:
- Simulation → Unity, server, Firebase, Nakama, Cloudflare or transport.
- Unity gameplay rules → duplicate server calculations.
- Server → Unity scene or rendering assemblies.
- Contracts → vendor-specific SDK or gameplay implementation.
- Content data → executable C#/JavaScript or arbitrary scripts.
- New X12O projects → legacy NEXUS domain logic or database schema.

## 4. Sharing C# assemblies and wire contracts
Preferred design:
1. Keep simulation domain types internal to the C# simulation API; expose stable commands, read-only observations, events and snapshots.
2. Keep network messages language-neutral and versioned under `contracts/protocol/` (for example JSON Schema or Protocol Buffers, selected by ADR).
3. Generate or validate transport DTOs per consumer from the schema; do not hand-maintain near-identical message definitions in Unity and server.
4. Do not expose internal mutable simulation objects directly to Unity or network clients.
5. If Unity references a compiled simulation assembly, prove its target framework/API compatibility with the pinned Unity release. If not compatible, use a controlled shared-source/package build or a separately versioned compatible assembly; never fork the rules.
6. Content schema validation happens before a content bundle is accepted by a match host.

The choice between JSON Schema/JSON and Protocol Buffers, and the exact assembly target framework, remain open until ADR and compatibility proof.

## 5. Ownership and change control
- Each project owns its build file, tests, dependencies and release version.
- Shared contract changes require review by all consumers and a compatibility fixture.
- A simulation rule change requires a GDD traceability link and deterministic regression test.
- A content change requires schema validation and content hash update.
- A Unity-only visual change must not change simulation state.
- Cross-project changes should be delivered in small commits with isolated CI.
- No project may silently change a locked GDD value; use the formal BAL process.

## 6. Security and secrets
Never commit Firebase service-account files, signing certificates, keystores, API tokens, private keys, passwords, production environment files, user data or crash dumps containing personal data. Use GitHub Actions secrets only after CI/provider approval. Keep Unity local caches, Library, Temp, Obj, Build, Logs and UserSettings out of version control as appropriate.

## 7. Acceptance checks before project creation
- ADR-001 confirms whether a .NET server exists and where it runs.
- ADR-002/003 define deterministic arithmetic and tick order.
- ADR-008 pins Unity/URP/toolchain compatibility.
- Contract format/versioning has a consumer compatibility test.
- Legacy path inventory is rechecked immediately before any new root or workflow is committed.
- New project can build independently without requiring the legacy app or production Cloudflare resources.
