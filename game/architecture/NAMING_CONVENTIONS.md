# X12O — Naming and Organization Conventions
## STEP 04 · GDD v2.0 · Baseline-1

**Status: PROPOSED CONVENTIONS.** Apply to new X12O files only after approval. Do not rename existing Flutter, Worker, migration or documentation files to conform.

## 1. General rules
- Use English ASCII for source paths, identifiers and machine-readable keys; documentation prose may be Arabic or English.
- Use descriptive names; avoid unexplained abbreviations except established terms such as AI, UI, API, DTO, ADR and GDD.
- Use lowercase kebab-case for Markdown documents and folders unless a platform requires a specific convention.
- Use stable IDs for game entities and content. Display names are localized text keys, never primary identifiers.
- Avoid generic names such as `Manager`, `Helper`, `Common`, `Data` or `Utils` without a domain qualifier.
- One primary responsibility per source file; split unrelated types.

## 2. Repository paths and documentation
| Item | Convention | Example |
|---|---|---|
| Folders | lowercase kebab-case | `match-server/`, `balance-reports/` |
| Markdown | `UPPER_SNAKE_CASE.md` for canonical architecture/requirements docs; otherwise kebab-case | `PROJECT_BOUNDARIES.md` |
| ADR | `ADR-NNN-short-title.md` | `ADR-001-server-runtime.md` |
| Test plan | descriptive suffix | `combat-test-matrix.md` |
| Architecture diagrams | Mermaid embedded in Markdown; separate only if reusable | `data-flow.mmd` |
| Content manifest | stable name + schema version | `cards.manifest.v1.json` |

## 3. C# projects and code
- Project and assembly names use `X12O.<Area>`, for example `X12O.Simulation`, `X12O.Content`, `X12O.AI`, `X12O.MatchServer`.
- C# namespaces use PascalCase and follow assembly boundaries: `X12O.Simulation.Combat`, `X12O.Simulation.Economy`.
- Types, methods, properties and public constants use PascalCase.
- Local variables and parameters use camelCase.
- Private instance fields use camelCase with a leading underscore (for example `_matchState`).
- Interfaces use `I` prefix (`ICommandValidator`); enums and enum members use PascalCase.
- Async methods end in `Async`; cancellation tokens are named `cancellationToken`.
- Avoid abbreviations in public APIs; use `Id` consistently (`MatchId`, `RegionId`).
- One public top-level type per file where practical; filename matches the primary type, e.g. `RegionOwnership.cs`.
- Tests use `<Subject>Tests.cs` or `<Subject>PropertyTests.cs`; test names describe condition and expected result.

## 4. Unity assets and scripts
- C# presentation scripts use PascalCase filenames and types: `SquadView.cs`, `RegionSelectionController.cs`.
- MonoBehaviours end with a role suffix when useful: `View`, `Presenter`, `Controller`, `Adapter`; avoid `Manager`.
- ScriptableObjects are presentation/configuration assets only, not an alternate authoritative rule database.
- Unity scenes use `SCN_<Purpose>`, e.g. `SCN_Bootstrap`, `SCN_Battlefield`.
- Prefabs use `PF_<Entity>`; materials `MAT_<Purpose>`; textures `TEX_<Purpose>`; audio `SFX_<Action>` or `MUS_<Theme>`; animation controllers `AC_<Entity>`.
- Unity asset names are PascalCase or the stated prefix form; do not rename imported licensed assets without checking metadata/references.
- Unity assembly definitions use `X12O.<Layer>.asmdef`, with explicit references and no circular dependencies.

## 5. IDs and content data
- Machine IDs are stable, immutable, uppercase snake case with a domain prefix and zero-padded number where appropriate: `CARD_001`, `SQUAD_001`, `BLDG_001`, `REGION_A_C`.
- Do not use localized/display names as IDs. Renaming a card's Arabic or English title must not change its ID.
- Content fields use camelCase in JSON unless a selected schema standard requires otherwise.
- Enumerated values use documented canonical strings, not translated labels.
- Units must be explicit in field names or schema metadata (e.g. `durationMs`, `rangeMeters`, `damagePerSecond`).
- Never encode a gameplay balance value in a filename.
- IDs already defined in the approved GDD/requirements are authoritative; do not regenerate them to fit this convention.

## 6. Commands, events and protocol
- Commands use imperative PascalCase names: `MoveSquad`, `ConstructBuilding`, `PlayCard`.
- Events use past-tense PascalCase names: `SquadMoved`, `BuildingCompleted`, `CardActivated`, `MatchEnded`.
- Message envelope fields are consistently named: `protocolVersion`, `matchId`, `clientSequence`, `serverSequence`, `simulationTick`, `contentHash`.
- Every message has a schema version and stable message type identifier.
- Never use client timestamps to resolve authoritative ordering.

## 7. Tests and fixtures
- Unit tests: `<Feature>Tests.cs`.
- Property tests: `<Invariant>PropertyTests.cs`.
- Golden fixtures: `<scenario>.golden.json` or a documented binary format with checksum.
- Network fault scenarios: `<scenario>.network.json`.
- Test data must state Baseline ID, content version and random seed.
- A failing deterministic test must print the first differing tick, event sequence and state hash.

## 8. Git and commit messages
Use Conventional Commits with scope:
- `docs(architecture): define repository boundaries`
- `feat(simulation): implement deterministic region ownership`
- `test(combat): add cohesion boundary scenarios`
- `build(ci): add isolated simulation workflow`

One commit should represent one coherent task. Do not combine legacy cleanup with new X12O work. Never commit generated build output, secrets or personal local settings.
