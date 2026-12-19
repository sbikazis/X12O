# X12O — Zero-Budget Redesign Decision Log

- **Revision:** ZBR-001
- **Branch:** `zero-budget-redesign`
- **Status:** Active
- **Authority:** Owner's explicit authorization to change any design or technical decision to make X12O feasible at USD 0 cash budget.

| ID | Decision | Status | Replaces | Rationale |
|---|---|---|---|---|
| ZD-001 | The 21-page X12O GDD v2.0 PDF is the design source to reinterpret; conflicting THE NEXUS documents are legacy, not authority for this redesign. | Locked | Conflicting NEXUS README/master spec | Prevents mixing two unrelated games. |
| ZD-002 | Redesign work is isolated on branch `zero-budget-redesign`; do not overwrite or delete the existing `main` branch or legacy systems during the redesign. | Locked | Direct edits on main | Preserves production data and a recovery path. |
| ZD-003 | Cash budget before first revenue is USD 0. No paid plans, cloud instances, licenses, domains, asset packs, or subscriptions are assumed. | Locked | Unity/cloud workstation spending assumptions | The project must remain feasible without upfront cash. |
| ZD-004 | The product becomes browser-first and PWA-capable; native app-store releases are deferred. | Locked | iOS-first, then Android native release | A browser build removes app-store account, signing, device, and native-build costs from the first release path. |
| ZD-005 | The rendering direction changes from Hybrid 3D to original 2D/2.5D tactical diorama using Canvas 2D and CSS; WebGL is not mandatory for the MVP. | Locked | Unity 6 + URP + Blender pipeline | Makes the game GPU-light and removes 3D asset production as an early blocker. |
| ZD-006 | The implementation language becomes TypeScript; simulation logic is a pure deterministic package shared by browser, AI, tests, and server. | Locked | C# simulation shared with Unity/.NET | One language/runtime avoids duplicated rules and a separate local toolchain. |
| ZD-007 | The first playable milestone is offline/browser PvE against AI, with no account or network requirement. | Locked | Networked match-first architecture | Enables a complete playable loop and repeatable tests before server costs/complexity. |
| ZD-008 | Cloudflare Pages + Workers + SQLite Durable Objects are the preferred free-tier online candidate, subject to quota proof and spending safeguards. | Provisional | Firebase + Nakama + dedicated .NET server | Consolidates hosting and real-time coordination; free-tier quotas may still constrain matches. |
| ZD-009 | The first public web build precedes native mobile distribution. | Locked | Native iOS-first release | Creates the earliest testable and potentially monetizable distribution path. |
| ZD-010 | Initial monetization is optional support / pay-what-you-want / cosmetic-only; no pay-to-win, loot boxes, or paid competitive power. | Locked | Store-first monetization assumptions | Preserves competitive fairness and minimizes implementation scope. |
| ZD-011 | Any seller account, payout, tax interview, or payment agreement requiring an adult must be handled by a parent/legal guardian; no age or identity rules are bypassed. | Locked | No prior payout workflow | The owner is under 18; platform and payment rules must be respected. |
| ZD-012 | Full Baseline-1 numeric scope is not automatically required for the first playable slice; the new GDD will define a smaller coherent MVP and a deliberate expansion path. | Locked | Building all 16 regions, five resources, and 60 cards before validation | Reduces scope while preserving a path to the intended strategic depth. |

## Decision details and verification

### ZD-004 — Browser-first
- **Gameplay impact:** Mouse and touch input are first-class. The browser build is the real product, not a throwaway mockup.
- **Technical impact:** Static client delivery; no native packaging in MVP.
- **Risk:** Browser/device compatibility and input/performance variation.
- **Verification:** Test on at least one desktop browser and one mobile browser; document supported browsers.

### ZD-005 — 2D/2.5D
- **Gameplay impact:** Camera and battlefield presentation must remain readable and communicate territory, squads, structures, and tactical effects.
- **Technical impact:** Canvas 2D first; procedural/vector art and sprite atlases; avoid mandatory GPU features.
- **Risk:** A flatter presentation may lose some of the original cinematic ambition.
- **Verification:** Build a gray-box battlefield and test legibility before final art.

### ZD-006 — TypeScript deterministic simulation
- **Gameplay impact:** No change to real-time strategy as the core genre.
- **Technical impact:** Fixed-step state updates, integer/fixed-point quantities, stable ordering, deterministic replay hashes.
- **Risk:** Floating-point, browser timing, and unordered iteration can still introduce divergence if not controlled.
- **Verification:** Same initial state and command stream must produce identical serialized state hashes across repeated Node/CI runs and browser runs.

### ZD-007 — Offline PvE first
- **Gameplay impact:** AI is the first opponent; online PvP is a later gate, not removed from the long-term target.
- **Technical impact:** No server required for the first complete match loop.
- **Risk:** AI may not adequately validate human-versus-human metagame.
- **Verification:** AI-vs-AI batch runs plus external human playtests before online release.

### ZD-008 — Cloudflare free-tier candidate
- **Gameplay impact:** Online match availability is subject to service quotas; the client must handle unavailable rooms and retries honestly.
- **Technical impact:** Worker HTTP/WebSocket gateway and one SQLite-backed Durable Object per room are the candidate topology.
- **Risk:** Free quotas, active-object duration, request/message counts, and service terms can change or be exceeded.
- **Verification:** Estimate worst-case messages per match; run a two-client 30-minute soak test; monitor quotas; never enable paid billing automatically.

### ZD-010 — First revenue
- **Gameplay impact:** Purchases cannot affect match strength or progression power.
- **Technical impact:** Keep payment processing outside the game client; use a compliant third-party creator platform if/when eligible.
- **Risk:** Revenue is not guaranteed; country, age, tax, and payout support may limit availability.
- **Verification:** Confirm eligibility and payout path with a parent/legal guardian before enabling payments.

## Supersession rule

This log governs the zero-budget redesign branch. A later decision may replace an entry only with a new ID and a written reason. No entry in this file means the corresponding feature is implemented or tested.
