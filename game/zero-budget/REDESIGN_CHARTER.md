# X12O — Zero-Budget Redesign Charter

- **Revision:** ZBR-001
- **Date:** 2026-12-19
- **Status:** Approved direction under the owner's explicit full redesign authorization
- **Target budget:** USD 0 in cash outlay before first revenue
- **Design source reviewed:** `X12O — الوثيقة الرئيسية النهائية v2.0 (Baseline-1)`, 21-page PDF
- **Repository:** `sbikazis/X12O`
- **Working branch:** `zero-budget-redesign`
- **Purpose:** Establish the new product, technical, delivery, and monetization baseline. This charter does not claim that the game has been implemented or tested.

## 1. Owner authorization

The owner explicitly authorized a complete redesign of all X12O game documents and decisions so the game can be developed with a zero-dollar cash budget. This includes gameplay, scope, art direction, platform, engine, architecture, hosting, delivery sequence, and monetization. Previous decisions may be replaced where they conflict with the zero-budget goal. The assistant may make and document decisions without requesting approval one by one.

This authorization does **not** authorize spending money, entering payment details, accepting paid plans, changing account security, publishing publicly, or making legal/financial commitments on the owner's behalf. Any service must remain on a verified free tier with spending disabled or hard limits configured where available.

## 2. Source and repository reconciliation

The 21-page X12O v2.0 PDF was found in the user's Library and reviewed. It defines the intended game as a real-time 1v1 territory/empire strategy game with a 30-minute cap, 16 regions, five resources, squads, buildings, 60 cards, deterministic simulation, AI, and mobile-first ambitions.

The current repository's root README and `game/X12O_MASTER_SPECIFICATION.md` describe a different product called **THE NEXUS** (turn-based cosmic hex strategy, Flutter/Dart, six forces). Those files conflict with the authoritative X12O v2.0 PDF and must not be used as the new game's design authority.

The previous NEXUS codebase and its production data are preserved. This redesign branch does not delete, migrate, or overwrite legacy source code, databases, Worker resources, or the old main branch. Existing NEXUS documents are treated as legacy/conflicting references until the new document set is complete and reviewed.

## 3. New product direction

### 3.1 Product definition

X12O becomes a **browser-first, installable 2D/2.5D real-time strategy game**. The core fantasy remains building an empire, controlling connected territories, managing a small economy, commanding squads, and using a compact set of tactical cards to outplay one opponent.

The game will be designed for desktop and mobile browsers first, with responsive touch and mouse controls. A Progressive Web App (PWA) may be installable where supported. Native iOS/Android store releases are deferred until revenue or a genuinely free, sustainable distribution route is available.

### 3.2 Art and presentation

- Replace Hybrid 3D/Unity/URP with an original **2D tactical diorama / 2.5D illustrated map**.
- Use Canvas 2D and standard browser rendering as the default; do not require WebGL or a dedicated GPU for the MVP.
- Use procedural geometry, layered vector shapes, CSS effects, simple sprite sheets, and original low-cost animations.
- Do not require Blender, paid asset packs, paid fonts, paid plugins, or commissioned 3D models.
- Preserve visual identity through strong silhouettes, terrain palettes, readable ownership, compact unit markers, and selective animation rather than asset volume.
- Accessibility and board readability outrank decoration.

### 3.3 Scope policy

The full game remains strategically deep, but content is released in validated slices. The first public playable slice is deliberately smaller than the eventual game. Features are not considered mandatory for the first release merely because they appeared in Baseline-1.

The initial slice prioritizes:
1. One compact symmetric map.
2. Territory ownership and capture.
3. A small economy with only resources that materially affect decisions.
4. Three clearly differentiated squad roles.
5. A small tactical card set with no random draw.
6. One useful AI opponent.
7. A complete match loop, clear victory conditions, replayable deterministic tests, and responsive UI.

The new GDD will set exact MVP values and define the migration path to the expanded game. Do not copy old Baseline-1 numbers into the MVP without re-evaluating their implementation and balance cost.

## 4. Zero-cost technology baseline

### 4.1 Client

- **Language:** TypeScript.
- **Runtime:** modern browser (HTML/CSS/Canvas 2D).
- **App form:** static web app / PWA.
- **Build tooling:** open-source TypeScript tooling pinned by lockfile.
- **Testing:** open-source unit and browser tests run in GitHub Actions where free quotas allow.
- **No Unity, no .NET runtime dependency, no paid IDE, and no mandatory local compiler installation.**

The game client must remain lightweight enough to be edited through GitHub's web interface and built in hosted CI. The user's 2011 MacBook is treated as a documentation/repository access device, not a Unity workstation.

### 4.2 Simulation

- A pure TypeScript simulation package with no DOM, Canvas, browser clock, or rendering dependencies.
- Fixed-step simulation and integer/fixed-point arithmetic for authoritative values.
- Explicit command ordering, stable IDs, deterministic state serialization, and state hashes.
- The same rules package is imported by the AI, browser client for previews, test runner, and server where practical.
- Rendering interpolates between simulation states; rendering frame rate never changes game outcomes.

### 4.3 Online service

- **Candidate zero-cost host:** Cloudflare Pages for static client delivery and Cloudflare Workers + SQLite-backed Durable Objects for small-scale real-time rooms.
- Keep all multiplayer services behind an interface so the game can run offline against AI without accounts or a network.
- Free-tier limits are hard product constraints, not assumptions of unlimited capacity. Current documented limits include 100,000 Worker requests/day and 10 ms CPU per ordinary Worker invocation; SQLite Durable Objects are available on Free with metered daily allocations and a 5 GB account storage cap. Exceeding free limits can cause operations to fail.
- Use server-authoritative match rooms only after load/usage estimates and a test prove that the intended tick/message design fits the free quotas.
- Do not promise unlimited concurrent matches or production-scale uptime on a free plan.
- No paid database, paid game server, paid matchmaking, paid analytics, or paid CDN is required for the MVP.

### 4.4 Repository and CI

- Keep all work in GitHub and the dedicated `zero-budget-redesign` branch until the new baseline is complete.
- Use GitHub Actions for reproducible lint, type-check, unit tests, content validation, and build checks, subject to the repository's free quota and visibility.
- Keep dependency count small and pin versions.
- Do not use the old Flutter app or NEXUS simulation as the new X12O runtime.
- Preserve the old main branch and all legacy code/data.

## 5. Platform and release sequence

1. **Web prototype:** runs locally in a browser and against AI; no account or server required.
2. **Public web alpha:** hosted on a free static host, with explicit limitations and no promise of always-on multiplayer.
3. **Small online test:** room-code 1v1 on free-tier infrastructure after quota and reconnect tests.
4. **First revenue experiment:** optional pay-what-you-want/supporter build or donation through a platform that supports the creator's legal age, country, tax and payout requirements. No pay-to-win.
5. **Reinvestment:** first proceeds fund the highest-impact bottleneck (device, hosting, art/audio, or store fees), based on evidence.
6. **Native mobile:** evaluate Android/iOS packaging only after the web build proves retention and the project has funds for store requirements, signing, devices, and release operations.

The web build is the actual product route, not a throwaway mockup. Native apps are distribution extensions, not a prerequisite to the first playable release.

## 6. Monetization principles

- Core competitive power is never sold.
- No loot boxes, random paid rewards, pay-to-win cards, or paid gameplay advantages.
- The first revenue test should be optional support / pay-what-you-want / cosmetic supporter content, not a complex in-game store.
- itch.io is a candidate distribution and voluntary-payment channel because creators can publish without an upfront platform fee and choose a revenue-share percentage. Payment processor fees, payout thresholds, identity/tax verification, regional payment availability, and age requirements still apply.
- The owner is a minor. Do not create seller/payment accounts, submit tax details, accept terms, or attempt payouts in the owner's name. A parent/legal guardian must handle any required adult-owned commercial account and payout compliance. Never bypass age or identity rules.
- Revenue is uncertain. The project plan must not assume a first-dollar date or treat donations as guaranteed income.

## 7. Gameplay design principles retained from X12O

The new GDD should preserve the strongest identity elements unless the new scope test demonstrates they are too expensive or harmful:
- Real-time 1v1 strategy rather than turn-based play.
- Territory control is central to the match, not decorative.
- Economy creates meaningful trade-offs and supports army upkeep.
- Squads have distinct roles and counterplay.
- Tactical cards are visible/known, skill-based choices; avoid random draw dependency.
- Match length is bounded and readable.
- A losing player has a comeback path without making victory arbitrary.
- Deterministic rules enable reproducible balance tests.
- No purchased competitive advantage.

These are design principles, not a commitment to preserve every old numeric value, card, terrain, building, or subsystem.

## 8. Delivery gates

### Gate Z0 — redesign baseline
- New GDD, architecture, MVP scope, data schemas, test plan, and free-tier risk register agree.
- All conflicting NEXUS documents are explicitly marked legacy in the new documentation index.
- No game implementation begins before the new MVP contract is internally consistent.

### Gate Z1 — simulation proof
- Headless TypeScript simulation runs without Unity or a GPU.
- Determinism, legal commands, territory ownership, economy, combat, victory, and replay tests pass in CI.
- A repeatable AI-vs-AI batch produces machine-readable results.

### Gate Z2 — playable browser slice
- One complete match can be played in a browser against AI.
- The UI works with mouse and touch.
- No paid service, external account, or local native build tool is required.

### Gate Z3 — online proof
- Two independent browsers complete a room-code match.
- Server validates all state-changing commands.
- Reconnect, duplicate/stale commands, simultaneous actions, match end, and persistence are tested.
- Measured usage remains within verified free-tier limits with a documented safety margin.

### Gate Z4 — first public release
- Clear onboarding, stable save behavior where applicable, privacy-minimal telemetry, accessibility checks, and crash/error reporting.
- No unresolved critical gameplay or security defects.
- Optional support/payment is enabled only after adult-managed account and payout requirements are met.

## 9. Explicitly superseded or deferred decisions

The following Baseline-1 decisions are **not carried forward automatically**:
- Unity 6 + URP and Hybrid 3D.
- iOS-first native release.
- Blender-dependent 3D asset pipeline.
- C# simulation shared with a .NET authoritative server.
- Firebase + Nakama + dedicated .NET server combination.
- Full 16-region / five-resource / 60-card scope in the first playable slice.
- Full 3D asset inventory, cinematic summon scenes, and extensive audio layers before gameplay validation.
- Native app-store release as a prerequisite for earning the first dollar.

The new GDD will decide whether and when expanded versions of these ideas return.

## 10. Current verified constraints and references

- User workstation: MacBook Pro 8,1 (2011), macOS 10.13.6, Intel HD Graphics 3000, 8 GB RAM, HDD. Unity 6.7 is not a viable target on this machine.
- No Unity Hub, Unity Editor, .NET SDK, full Xcode, Android SDK, or Homebrew was found in the supplied diagnostic output. VS Code is installed. Git 2.17.2 and Java 17 are present.
- Cloudflare Workers Free: https://developers.cloudflare.com/workers/platform/pricing/
- Cloudflare Workers limits: https://developers.cloudflare.com/workers/platform/limits/
- Cloudflare Durable Objects Free limits: https://developers.cloudflare.com/durable-objects/platform/pricing/
- Cloudflare Pages limits: https://developers.cloudflare.com/pages/platform/limits/
- itch.io creator FAQ: https://itch.io/docs/creators/faq
- itch.io pricing: https://itch.io/docs/creators/pricing
- itch.io payments and payouts: https://itch.io/docs/creators/payments

## 11. Change control

Every major redesign decision is recorded in `DECISION_LOG.md` with:
- ID and date.
- Previous decision.
- New decision.
- Zero-budget reason.
- Gameplay impact.
- Technical impact.
- Risk and fallback.
- Verification required.

A decision is not called implemented or tested merely because it is documented. All free-tier assumptions must be rechecked before launch because provider quotas and terms can change.
