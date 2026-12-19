# X12O — Proposed Repository Structure
## STEP 04 · GDD v2.0 · Baseline-1

**Status: PROPOSAL ONLY — NOT IMPLEMENTED.** STEP 03 architecture ADRs remain unapproved. This document describes the target layout; it does not create directories, projects, workflows, packages or services.

## 1. Design principles
1. Preserve the existing Flutter/NEXUS application and Cloudflare Worker as-is. No mass moves, renames or cleanup.
2. Place all new X12O v2.0 implementation beneath clearly separated top-level roots.
3. Keep the authoritative simulation portable C# with no UnityEngine or vendor dependencies.
4. Keep Unity presentation separate from gameplay rules.
5. Share versioned schemas and content definitions, not duplicated hand-maintained rule logic.
6. Create a folder or project only when a real deliverable is ready; do not add empty project shells.
7. Keep documentation and ADRs in `game/`; GitHub Actions workflows remain in `.github/workflows/`.
8. This layout is conditional on approval of the STEP 03 ADRs, especially server runtime, deterministic arithmetic and protocol.

## 2. Proposed target tree

~~~text
X12O/
├── .github/
│   └── workflows/
│       ├── flutter-ci.yml                 # EXISTING — preserve
│       ├── worker-ci.yml                  # EXISTING — preserve
│       ├── simulation-ci.yml               # FUTURE — after C# project exists
│       ├── unity-ci.yml                    # FUTURE — after Unity project exists
│       ├── match-server-ci.yml             # FUTURE — after server approval
│       └── content-validation.yml          # FUTURE — when content schema exists
│
├── android/                                # EXISTING Flutter app — preserve
├── lib/                                    # EXISTING Flutter app — preserve
├── test/                                   # EXISTING Flutter tests — preserve
├── worker/                                 # EXISTING Cloudflare Worker — preserve
│   ├── migrations/                          # EXISTING D1 migrations — preserve
│   └── wrangler.jsonc                       # EXISTING Worker configuration — preserve
├── pubspec.yaml                            # EXISTING — preserve
├── pubspec.lock                            # EXISTING — preserve
├── analysis_options.yaml                   # EXISTING — preserve
│
├── game/
│   ├── architecture/
│   │   ├── SYSTEM_ARCHITECTURE.md
│   │   ├── COMPONENT_BOUNDARIES.md
│   │   ├── DATA_FLOW.md
│   │   ├── TECHNOLOGY_EVALUATION.md
│   │   ├── REPOSITORY_STRUCTURE.md         # this document
│   │   ├── PROJECT_BOUNDARIES.md
│   │   ├── NAMING_CONVENTIONS.md
│   │   └── adr/
│   │       ├── ADR-001-server-runtime.md   # create only when decision is reviewed
│   │       └── ...
│   ├── design/                             # GDD, approved design references
│   ├── implementation/                    # requirements, traceability, open questions
│   ├── balance/                            # approved balance tables and test targets
│   └── production/                         # milestones, release gates, asset register
│
├── contracts/                              # language-neutral integration contracts
│   ├── protocol/
│   │   ├── commands/
│   │   ├── events/
│   │   └── snapshots/
│   ├── content/
│   │   ├── schemas/
│   │   └── manifests/
│   └── compatibility/
│
├── content/                                # authored, versioned game data (not executable code)
│   ├── cards/
│   ├── terrain/
│   ├── buildings/
│   ├── squads/
│   ├── maps/
│   └── manifests/
│
├── simulation/                             # portable C# domain and deterministic rules
│   ├── X12O.Simulation/
│   ├── X12O.Simulation.Tests/
│   ├── X12O.Content/
│   └── X12O.AI/
│
├── server/                                 # only if .NET match host is approved
│   ├── X12O.MatchServer/
│   ├── X12O.MatchServer.Tests/
│   └── X12O.Matchmaking/                   # only if custom matchmaking is selected
│
├── unity/
│   └── X12O/                               # Unity project root
│       ├── Assets/
│       │   ├── _Project/
│       │   │   ├── Art/
│       │   │   ├── Audio/
│       │   │   ├── Materials/
│       │   │   ├── Prefabs/
│       │   │   ├── Scenes/
│       │   │   ├── Scripts/
│       │   │   │   ├── Presentation/
│       │   │   │   ├── UI/
│       │   │   │   ├── Input/
│       │   │   │   ├── Camera/
│       │   │   │   └── Adapters/
│       │   │   ├── Settings/
│       │   │   └── Tests/
│       │   └── ...
│       ├── Packages/
│       ├── ProjectSettings/
│       └── UserSettings/                   # ignored/local; never commit user state
│
├── tools/
│   └── x12o/
│       ├── content-validator/
│       ├── balance-reports/
│       ├── replay-inspector/
│       └── build-scripts/
│
└── docs/                                   # optional public-facing technical guides
~~~

The tree deliberately shows existing Flutter/Worker paths alongside proposed roots. The old application paths are not to be moved under `legacy/` or nested inside the Unity project. The Unity project contains only Unity-specific assets, scenes, settings and presentation code.

## 3. Folder responsibilities

| Path | Responsibility | Creation gate |
|---|---|---|
| `.github/workflows/` | Independent CI lanes | Add one workflow only when its target can build/test |
| `game/design/` | Authoritative GDD and design appendices | Preserve approved source/version |
| `game/implementation/` | Requirements, traceability, open questions | Already exists |
| `game/architecture/` | Architecture, boundaries, ADRs | Already exists |
| `game/balance/` | Approved balance datasets and analysis | When balance data is separated from GDD |
| `game/production/` | Milestones, release criteria, asset/license register | As needed |
| `contracts/` | Protocol, event, snapshot and content schemas | After ADRs define versioning |
| `content/` | Data-driven card, unit, building, terrain and map definitions | After schema and authoring format approved |
| `simulation/` | C# rules engine, deterministic utilities, AI and headless tests | After simulation ADR approval |
| `server/` | Online match host and optional custom matchmaking | After server runtime/hosting ADR |
| `unity/X12O/` | Unity project and presentation layer | After structure and engine version approval |
| `tools/x12o/` | Validation, analysis and build utilities | Create only for an actual tool |
| `docs/` | Developer onboarding and operational guides | Optional; avoid duplicating `game/` architecture |

## 4. Project and test placement
- Simulation unit, property, golden-vector and replay tests live in `simulation/X12O.Simulation.Tests/`.
- Server protocol, lifecycle, recovery and integration tests live in `server/X12O.MatchServer.Tests/`.
- Unity EditMode/PlayMode tests live under `unity/X12O/Assets/_Project/Tests/` and are grouped by test assembly.
- Cross-component contract fixtures live in `contracts/compatibility/` or a dedicated test-fixture project only when consumers exist.
- Content schema and reference validation runs in CI; balance simulations are reports, not hand-edited runtime state.
- Do not put all tests in the old Flutter `test/` folder or the Unity project.

## 5. CI/CD layout
GitHub Actions requires workflow files under `.github/workflows/`; keep the two existing workflows unchanged. New workflows must use path filters and independent toolchains:
- Simulation: `simulation/**`, `contracts/**`, relevant content schemas.
- Unity: `unity/X12O/**`, shared simulation/content dependencies.
- Server: `server/**`, `simulation/**`, `contracts/**`.
- Content: `content/**`, `contracts/content/**`, validator tools.
Never make legacy Flutter/Worker workflows depend on Unity, .NET or new paid services.

## 6. Files and paths that remain outside the new projects
Keep root Flutter files and directories, Worker source/configuration, D1 migrations, Wrangler configuration, Durable Object bindings/classes, Flutter CI and Worker CI where they currently are. Do not copy old NEXUS gameplay models, board state, turn/AP/Energy rules, replay/event formats or match logic into the new simulation. Do not put credentials, signing keys, service account JSON, local caches, generated Library/Temp/Build output or user-specific Unity settings in Git.

## 7. Adoption sequence
1. Approve or amend the three STEP 04 documents.
2. Approve relevant STEP 03 ADRs.
3. Create only the minimal project root for the next approved implementation task.
4. Add build/test workflow after the project can pass locally.
5. Expand structure when a real subsystem is introduced.

**No physical project directories or empty source files are created by STEP 04.**
